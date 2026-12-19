import Foundation

/// Outcome of advancing a `HoldKeyTracker` at a given timestamp.
public enum HoldTickResult: Equatable, Sendable {
    case idle
    case inProgress(Double)
    case unlocked
}

/// Tracks continuous holding of a single unlock key with cloth-safety cancellation.
///
/// - Ignores key auto-repeat events while already holding (and stray auto-repeats while idle).
/// - Resets immediately if any other key or new modifier is pressed during the hold.
public struct HoldKeyTracker: Equatable, Sendable {
    public let targetKeyCode: KeyCode
    public let requiredDuration: TimeInterval

    public private(set) var startedAt: Date?
    public private(set) var progress: Double = 0

    public var isHolding: Bool {
        startedAt != nil
    }

    public init(targetKeyCode: KeyCode = .escape, requiredDuration: TimeInterval = 3.0) {
        self.targetKeyCode = targetKeyCode
        self.requiredDuration = max(0.5, requiredDuration)
    }

    public mutating func handleKeyDown(keyCode: KeyCode, isAutoRepeat: Bool, now: Date) {
        if keyCode == targetKeyCode {
            guard !isAutoRepeat else { return }
            if startedAt == nil {
                startedAt = now
                progress = 0
            }
        } else {
            // Cloth safety: touching any adjacent key cancels the hold immediately.
            reset()
        }
    }

    public mutating func handleKeyUp(keyCode: KeyCode) {
        if keyCode == targetKeyCode {
            reset()
        }
    }

    public mutating func handleModifierPressed() {
        if isHolding {
            reset()
        }
    }

    public mutating func tick(now: Date) -> HoldTickResult {
        guard let startedAt else {
            progress = 0
            return .idle
        }

        let elapsed = max(0, now.timeIntervalSince(startedAt))
        let ratio = min(1.0, elapsed / requiredDuration)
        progress = ratio

        if elapsed >= requiredDuration {
            reset()
            return .unlocked
        }
        return .inProgress(ratio)
    }

    public mutating func reset() {
        startedAt = nil
        progress = 0
    }
}
