import AppKit
import Combine
import Foundation
import MacCleanLockCore

/// Central `@MainActor` coordinator connecting `CleaningSessionStateMachine`, macOS input blocking,
/// cursor decoupling, display sleep assertion, multi-screen overlays, global shortcut, and UI.
@MainActor
final class CleaningSessionCoordinator: ObservableObject {
    @Published var settings: AppSettings {
        didSet {
            var sanitized = settings
            sanitized.sanitize()
            if sanitized != settings {
                settings = sanitized
                return
            }
            settingsStore.save(sanitized)
            configureGlobalShortcut()
        }
    }

    @Published var selectedDuration: CleaningDuration
    @Published private(set) var phase: SessionPhase = .idle
    @Published var lastErrorMessage: String?
    @Published var showsStalePermissionHint: Bool = false

    let permissionService = AccessibilityPermissionService()
    let updateChecker = GitHubUpdateChecker()
    let launchAtLogin = LaunchAtLoginService()

    var onRequestPermissionOnboarding: (() -> Void)?
    var onRequestSettingsWindow: (() -> Void)?

    var isLocked: Bool {
        phase.isLocked
    }

    var lockedSnapshot: LockedSnapshot? {
        if case let .locked(snapshot) = phase {
            return snapshot
        }
        return nil
    }

    private let settingsStore: AppSettingsStore
    private let inputBlocker = CGEventInputBlocker()
    private let cursorController = CursorController()
    private let displaySleepAssertion = DisplaySleepAssertion()
    private let globalShortcutMonitor = GlobalShortcutMonitor()
    private let lifecycleObserver = SystemLifecycleObserver()
    private let overlayManager = CleaningOverlayManager()

    private var stateMachine = CleaningSessionStateMachine()
    private var tickTimer: Timer?
    private var isRecordingShortcut: Bool = false

    init(settingsStore: AppSettingsStore = AppSettingsStore()) {
        self.settingsStore = settingsStore
        let loaded = settingsStore.load()
        self.settings = loaded
        self.selectedDuration = loaded.defaultDuration

        lifecycleObserver.onSystemSleep = { [weak self] in
            Task { @MainActor in
                guard let self, self.isLocked, self.settings.unlockOnSystemSleep else { return }
                self.endCleaning(reason: .systemSleep)
            }
        }
        lifecycleObserver.onScreensChanged = { [weak self] in
            Task { @MainActor in
                guard let self, self.isLocked else { return }
                self.overlayManager.rebuildOverlays(coordinator: self)
            }
        }
        lifecycleObserver.onTerminateSignal = { [weak self] in
            Task { @MainActor in
                self?.emergencyCleanup()
                NSApp.terminate(nil)
            }
        }
        lifecycleObserver.start()
        configureGlobalShortcut()
    }

    func startCleaning(duration: CleaningDuration? = nil) {
        guard !isLocked else { return }

        lastErrorMessage = nil
        showsStalePermissionHint = false

        if !permissionService.refresh() {
            onRequestPermissionOnboarding?()
            return
        }

        let targetDuration = duration ?? selectedDuration

        do {
            try inputBlocker.start { [weak self] event in
                MainActor.assumeIsolated {
                    self?.handleBlockedKeyEvent(event)
                }
            }
        } catch {
            showsStalePermissionHint = true
            lastErrorMessage = error.localizedDescription
            onRequestPermissionOnboarding?()
            return
        }

        globalShortcutMonitor.setPaused(true)
        stateMachine.startLock(duration: targetDuration, settings: settings, now: Date())
        phase = stateMachine.phase

        cursorController.lockCursor()
        if settings.keepDisplayAwake {
            displaySleepAssertion.acquire()
        }
        overlayManager.showOverlays(coordinator: self)
        startTickTimer()
    }

    func endCleaning(reason: UnlockReason) {
        guard isLocked || inputBlocker.isActive || cursorController.isLocked else {
            return
        }

        stopTickTimer()
        overlayManager.hideOverlays()
        displaySleepAssertion.release()
        cursorController.unlockCursor()
        inputBlocker.stop()

        _ = stateMachine.forceUnlock(reason: reason)
        phase = .idle
        globalShortcutMonitor.setPaused(isRecordingShortcut)
    }

    func emergencyCleanup() {
        stopTickTimer()
        overlayManager.hideOverlays()
        displaySleepAssertion.release()
        cursorController.unlockCursor()
        inputBlocker.stop()
        _ = stateMachine.forceUnlock(reason: .manual)
        phase = .idle
        CursorController.emergencyRestore()
    }

    func resetSettingsToDefaults() {
        let defaults = settingsStore.reset()
        settings = defaults
        selectedDuration = defaults.defaultDuration
    }

    func setShortcutRecordingActive(_ active: Bool) {
        isRecordingShortcut = active
        globalShortcutMonitor.setPaused(active || isLocked)
    }

    func runAutomaticUpdateCheckIfNeeded() {
        updateChecker.performAutomaticCheckIfNeeded(isEnabled: settings.autoCheckUpdatesWeekly)
    }

    func activeUnlockSummaryLines() -> [String] {
        var lines: [String] = []
        if settings.holdToUnlockEnabled {
            let secs = Int(settings.holdDuration)
            lines.append("Hold \(settings.holdKey.displayName) for \(secs)s")
        }
        if settings.shortcutUnlockEnabled && settings.unlockShortcut.isValid {
            lines.append("Press \(settings.unlockShortcut.displayString)")
        }
        return lines
    }

    private func handleBlockedKeyEvent(_ event: KeyInputEvent) {
        let action = stateMachine.handleKeyEvent(event, now: Date())
        switch action {
        case .none:
            break
        case let .stateChanged(newPhase):
            phase = newPhase
        case let .unlocked(reason):
            // Never tear down the CGEventTap synchronously inside its own callback.
            DispatchQueue.main.async { [weak self] in
                self?.endCleaning(reason: reason)
            }
        }
    }

    private func startTickTimer() {
        stopTickTimer()
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handleTick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        tickTimer = timer
    }

    private func stopTickTimer() {
        tickTimer?.invalidate()
        tickTimer = nil
    }

    private func handleTick() {
        let action = stateMachine.tick(now: Date())
        switch action {
        case .none:
            break
        case let .stateChanged(newPhase):
            phase = newPhase
        case let .unlocked(reason):
            endCleaning(reason: reason)
        }
    }

    private func configureGlobalShortcut() {
        guard settings.globalLockShortcutEnabled && settings.globalLockShortcut.isValid else {
            globalShortcutMonitor.stop()
            return
        }
        globalShortcutMonitor.start(shortcut: settings.globalLockShortcut) { [weak self] in
            Task { @MainActor in
                self?.startCleaning()
            }
        }
        globalShortcutMonitor.setPaused(isLocked || isRecordingShortcut)
    }
}
