import AppKit
import Foundation
import MacCleanLockCore

/// Monitors a user-configured global shortcut (e.g., `⌃⌥⌘L`) to start Cleaning Mode while idle.
/// Automatically paused while locked or while recording a shortcut in Settings.
final class GlobalShortcutMonitor {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var activeShortcut: UnlockShortcut?
    private var onTrigger: (() -> Void)?
    private var isPaused: Bool = false

    deinit {
        stop()
    }

    func start(shortcut: UnlockShortcut, onTrigger: @escaping () -> Void) {
        stop()
        guard shortcut.isValid else { return }

        activeShortcut = shortcut
        self.onTrigger = onTrigger
        isPaused = false

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event: event)
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if self.matches(event: event) {
                self.onTrigger?()
                return nil
            }
            return event
        }
    }

    func setPaused(_ paused: Bool) {
        isPaused = paused
    }

    func stop() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
        activeShortcut = nil
        onTrigger = nil
    }

    private func handle(event: NSEvent) {
        if matches(event: event) {
            DispatchQueue.main.async { [weak self] in
                self?.onTrigger?()
            }
        }
    }

    private func matches(event: NSEvent) -> Bool {
        guard !isPaused, let shortcut = activeShortcut else { return false }
        let modifiers = Self.modifierFlags(from: event.modifierFlags)
        let keyCode = KeyCode(rawValue: event.keyCode)
        return ShortcutMatcher.matches(
            keyCode: keyCode,
            modifiers: modifiers,
            shortcut: shortcut,
            isAutoRepeat: event.isARepeat
        )
    }

    static func modifierFlags(from flags: NSEvent.ModifierFlags) -> ModifierFlags {
        var result: ModifierFlags = []
        let clean = flags.intersection(.deviceIndependentFlagsMask)
        if clean.contains(.command) { result.insert(.command) }
        if clean.contains(.shift) { result.insert(.shift) }
        if clean.contains(.option) { result.insert(.option) }
        if clean.contains(.control) { result.insert(.control) }
        return result
    }
}
