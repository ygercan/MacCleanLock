import Foundation

/// Pure matcher for keyboard shortcuts.
public enum ShortcutMatcher {
    public static func matches(
        keyCode: KeyCode,
        modifiers: ModifierFlags,
        shortcut: UnlockShortcut,
        isAutoRepeat: Bool
    ) -> Bool {
        guard !isAutoRepeat, shortcut.isValid else {
            return false
        }
        return keyCode == shortcut.keyCode && modifiers == shortcut.modifiers
    }
}
