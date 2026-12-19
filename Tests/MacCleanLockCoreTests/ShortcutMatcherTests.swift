import XCTest
@testable import MacCleanLockCore

final class ShortcutMatcherTests: XCTestCase {
    func testExactMatchSucceeds() {
        let shortcut = UnlockShortcut.defaultUnlock
        XCTAssertTrue(
            ShortcutMatcher.matches(
                keyCode: .u,
                modifiers: [.command, .shift],
                shortcut: shortcut,
                isAutoRepeat: false
            )
        )
    }

    func testMissingModifierFails() {
        let shortcut = UnlockShortcut.defaultUnlock
        XCTAssertFalse(
            ShortcutMatcher.matches(
                keyCode: .u,
                modifiers: [.command],
                shortcut: shortcut,
                isAutoRepeat: false
            )
        )
    }

    func testExtraModifierFails() {
        let shortcut = UnlockShortcut.defaultUnlock
        XCTAssertFalse(
            ShortcutMatcher.matches(
                keyCode: .u,
                modifiers: [.command, .shift, .option],
                shortcut: shortcut,
                isAutoRepeat: false
            )
        )
    }

    func testAutoRepeatIsIgnored() {
        let shortcut = UnlockShortcut.defaultUnlock
        XCTAssertFalse(
            ShortcutMatcher.matches(
                keyCode: .u,
                modifiers: [.command, .shift],
                shortcut: shortcut,
                isAutoRepeat: true
            )
        )
    }

    func testValidityRequiresTwoModifiersAndNonModifierKey() {
        let singleModifier = UnlockShortcut(keyCode: .u, modifiers: [.command])
        XCTAssertFalse(singleModifier.isValid)

        let modifierAsPrimaryKey = UnlockShortcut(keyCode: KeyCode(rawValue: 55), modifiers: [.shift, .option])
        XCTAssertFalse(modifierAsPrimaryKey.isValid)

        let valid = UnlockShortcut(keyCode: .l, modifiers: [.control, .option, .command])
        XCTAssertTrue(valid.isValid)
        XCTAssertEqual(valid.displayString, "⌃⌥⌘L")
    }
}
