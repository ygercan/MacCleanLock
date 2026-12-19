import Foundation

/// Reason a cleaning lock session ended.
public enum UnlockReason: Equatable, Sendable {
    case holdKey
    case shortcut
    case timerExpired
    case systemSleep
    case manual
    case error
}

/// UI-facing snapshot while Cleaning Mode is active.
public struct LockedSnapshot: Equatable, Sendable {
    public let startedAt: Date
    public let duration: CleaningDuration
    public var remainingSeconds: TimeInterval?
    public var holdProgress: Double
    public var isHoldingUnlockKey: Bool
    public var hudDimmed: Bool

    public init(
        startedAt: Date,
        duration: CleaningDuration,
        remainingSeconds: TimeInterval?,
        holdProgress: Double = 0,
        isHoldingUnlockKey: Bool = false,
        hudDimmed: Bool = false
    ) {
        self.startedAt = startedAt
        self.duration = duration
        self.remainingSeconds = remainingSeconds
        self.holdProgress = holdProgress
        self.isHoldingUnlockKey = isHoldingUnlockKey
        self.hudDimmed = hudDimmed
    }
}

/// High-level state of a cleaning session.
public enum SessionPhase: Equatable, Sendable {
    case idle
    case locked(LockedSnapshot)

    public var isLocked: Bool {
        if case .locked = self { return true }
        return false
    }
}

/// Keyboard events forwarded into the state machine while input is blocked.
public enum KeyInputEvent: Equatable, Sendable {
    case keyDown(KeyCode, ModifierFlags, isAutoRepeat: Bool)
    case keyUp(KeyCode)
    case modifiersChanged(ModifierFlags)
}

/// Result returned by state machine transitions.
public enum SessionAction: Equatable, Sendable {
    case none
    case stateChanged(SessionPhase)
    case unlocked(UnlockReason)
}

/// Pure domain state machine coordinating lock lifecycle, countdown timer, hold-to-unlock,
/// shortcut unlock, and HUD auto-dimming.
public struct CleaningSessionStateMachine: Equatable, Sendable {
    public static let hudDimDelay: TimeInterval = 3.0

    public private(set) var phase: SessionPhase = .idle

    private var activeSettings: AppSettings = .default
    private var holdTracker: HoldKeyTracker = HoldKeyTracker()
    private var activeModifiers: ModifierFlags = []

    public init() {}

    @discardableResult
    public mutating func startLock(
        duration: CleaningDuration,
        settings: AppSettings,
        now: Date
    ) -> SessionAction {
        guard !phase.isLocked else { return .none }

        let sanitized = settings.sanitized()
        activeSettings = sanitized
        holdTracker = HoldKeyTracker(
            targetKeyCode: sanitized.holdKey,
            requiredDuration: sanitized.holdDuration
        )
        activeModifiers = []

        let snapshot = LockedSnapshot(
            startedAt: now,
            duration: duration,
            remainingSeconds: duration.seconds,
            holdProgress: 0,
            isHoldingUnlockKey: false,
            hudDimmed: false
        )
        phase = .locked(snapshot)
        return .stateChanged(phase)
    }

    @discardableResult
    public mutating func handleKeyEvent(_ event: KeyInputEvent, now: Date) -> SessionAction {
        guard case .locked(var snapshot) = phase else {
            return .none
        }

        switch event {
        case let .keyDown(keyCode, modifiers, isAutoRepeat):
            activeModifiers = modifiers

            if activeSettings.shortcutUnlockEnabled,
               ShortcutMatcher.matches(
                   keyCode: keyCode,
                   modifiers: modifiers,
                   shortcut: activeSettings.unlockShortcut,
                   isAutoRepeat: isAutoRepeat
               ) {
                return forceUnlock(reason: .shortcut)
            }

            if activeSettings.holdToUnlockEnabled {
                if !modifiers.isEmpty {
                    // Cloth safety: holding a modifier while pressing the hold key cancels/prevents hold-to-unlock.
                    holdTracker.reset()
                } else {
                    holdTracker.handleKeyDown(keyCode: keyCode, isAutoRepeat: isAutoRepeat, now: now)
                }
            }

        case let .keyUp(keyCode):
            if activeSettings.holdToUnlockEnabled {
                holdTracker.handleKeyUp(keyCode: keyCode)
            }

        case let .modifiersChanged(newModifiers):
            let addedModifiers = newModifiers.subtracting(activeModifiers)
            activeModifiers = newModifiers
            if activeSettings.holdToUnlockEnabled && !addedModifiers.isEmpty {
                holdTracker.handleModifierPressed()
            }
        }

        snapshot.isHoldingUnlockKey = holdTracker.isHolding
        snapshot.holdProgress = holdTracker.progress
        snapshot.hudDimmed = Self.shouldDimHUD(
            startedAt: snapshot.startedAt,
            now: now,
            isHoldingUnlockKey: snapshot.isHoldingUnlockKey
        )
        phase = .locked(snapshot)
        return .stateChanged(phase)
    }

    @discardableResult
    public mutating func tick(now: Date) -> SessionAction {
        guard case .locked(var snapshot) = phase else {
            return .none
        }

        let elapsed = max(0, now.timeIntervalSince(snapshot.startedAt))

        if let totalSeconds = snapshot.duration.seconds {
            let remaining = max(0, totalSeconds - elapsed)
            snapshot.remainingSeconds = remaining
            if remaining <= 0 {
                return forceUnlock(reason: .timerExpired)
            }
        } else {
            snapshot.remainingSeconds = nil
        }

        if activeSettings.holdToUnlockEnabled {
            switch holdTracker.tick(now: now) {
            case .idle:
                snapshot.holdProgress = 0
                snapshot.isHoldingUnlockKey = false
            case let .inProgress(progress):
                snapshot.holdProgress = progress
                snapshot.isHoldingUnlockKey = true
            case .unlocked:
                return forceUnlock(reason: .holdKey)
            }
        } else {
            snapshot.holdProgress = 0
            snapshot.isHoldingUnlockKey = false
        }

        snapshot.hudDimmed = Self.shouldDimHUD(
            startedAt: snapshot.startedAt,
            now: now,
            isHoldingUnlockKey: snapshot.isHoldingUnlockKey
        )

        let updatedPhase = SessionPhase.locked(snapshot)
        if updatedPhase == phase {
            return .none
        }
        phase = updatedPhase
        return .stateChanged(updatedPhase)
    }

    @discardableResult
    public mutating func forceUnlock(reason: UnlockReason) -> SessionAction {
        guard phase.isLocked else { return .none }
        holdTracker.reset()
        activeModifiers = []
        phase = .idle
        return .unlocked(reason)
    }

    private static func shouldDimHUD(
        startedAt: Date,
        now: Date,
        isHoldingUnlockKey: Bool
    ) -> Bool {
        guard !isHoldingUnlockKey else { return false }
        return now.timeIntervalSince(startedAt) >= hudDimDelay
    }
}
