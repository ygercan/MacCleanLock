import Foundation

/// Canonical set of keyboard modifier flags used across core matching and persistence.
public struct ModifierFlags: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let command = ModifierFlags(rawValue: 1 << 0)
    public static let shift = ModifierFlags(rawValue: 1 << 1)
    public static let option = ModifierFlags(rawValue: 1 << 2)
    public static let control = ModifierFlags(rawValue: 1 << 3)

    /// Number of active modifiers in this set.
    public var count: Int {
        var total = 0
        if contains(.control) { total += 1 }
        if contains(.option) { total += 1 }
        if contains(.shift) { total += 1 }
        if contains(.command) { total += 1 }
        return total
    }

    /// Canonical macOS symbol ordering (`⌃⌥⇧⌘`).
    public var symbols: String {
        var result = ""
        if contains(.control) { result.append("⌃") }
        if contains(.option) { result.append("⌥") }
        if contains(.shift) { result.append("⇧") }
        if contains(.command) { result.append("⌘") }
        return result
    }
}
