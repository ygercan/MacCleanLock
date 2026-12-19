import Foundation

/// Auto-unlock timer options for a cleaning session.
public enum CleaningDuration: String, CaseIterable, Codable, Identifiable, Sendable {
    case thirtySeconds
    case oneMinute
    case twoMinutes
    case fiveMinutes
    case unlimited

    public var id: String { rawValue }

    /// Duration in seconds, or `nil` for manual unlock only.
    public var seconds: TimeInterval? {
        switch self {
        case .thirtySeconds: return 30
        case .oneMinute: return 60
        case .twoMinutes: return 120
        case .fiveMinutes: return 300
        case .unlimited: return nil
        }
    }

    /// Compact label for segmented pickers and menu controls.
    public var shortLabel: String {
        switch self {
        case .thirtySeconds: return "30s"
        case .oneMinute: return "1m"
        case .twoMinutes: return "2m"
        case .fiveMinutes: return "5m"
        case .unlimited: return "∞"
        }
    }

    /// Descriptive label for settings menus.
    public var displayName: String {
        switch self {
        case .thirtySeconds: return "30 seconds"
        case .oneMinute: return "1 minute"
        case .twoMinutes: return "2 minutes"
        case .fiveMinutes: return "5 minutes"
        case .unlimited: return "Unlimited (Manual)"
        }
    }

    /// Formats remaining seconds as `MM:SS`, rounding sub-second remainders up so `00:00` only appears on expiry.
    public static func formatRemaining(_ seconds: TimeInterval) -> String {
        let clamped = max(0, seconds)
        let wholeSeconds = Int(ceil(clamped))
        let minutes = wholeSeconds / 60
        let remaining = wholeSeconds % 60
        return String(format: "%02d:%02d", minutes, remaining)
    }
}
