import Foundation

/// A keyboard shortcut combining at least two modifiers with a non-modifier key.
public struct UnlockShortcut: Codable, Hashable, Sendable {
    public var keyCode: KeyCode
    public var modifiers: ModifierFlags

    public init(keyCode: KeyCode, modifiers: ModifierFlags) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    /// Default shortcut used to unlock Cleaning Mode (`⇧⌘U`).
    public static let defaultUnlock = UnlockShortcut(
        keyCode: .u,
        modifiers: [.command, .shift]
    )

    /// Default global shortcut used to start Cleaning Mode (`⌃⌥⌘L`).
    public static let defaultGlobalLock = UnlockShortcut(
        keyCode: .l,
        modifiers: [.control, .option, .command]
    )

    /// Requires at least two modifiers and a non-modifier primary key to prevent accidental triggers.
    public var isValid: Bool {
        modifiers.count >= 2 && !keyCode.isModifier
    }

    /// Canonical macOS shortcut label (e.g., `⇧⌘U`).
    public var displayString: String {
        modifiers.symbols + keyCode.displayName
    }
}
