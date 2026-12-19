import XCTest
@testable import MacCleanLockCore

final class AppSettingsTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "com.ygercan.maccleanlock.tests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        if let suiteName {
            userDefaults?.removePersistentDomain(forName: suiteName)
        }
        userDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsAreValid() {
        let defaults = AppSettings.default
        XCTAssertTrue(defaults.holdToUnlockEnabled)
        XCTAssertEqual(defaults.holdKey, .escape)
        XCTAssertEqual(defaults.holdDuration, 3.0)
        XCTAssertTrue(defaults.shortcutUnlockEnabled)
        XCTAssertTrue(defaults.unlockShortcut.isValid)
        XCTAssertTrue(defaults.globalLockShortcut.isValid)
        XCTAssertEqual(defaults.defaultDuration, .oneMinute)
        XCTAssertTrue(defaults.keepDisplayAwake)
        XCTAssertTrue(defaults.unlockOnSystemSleep)
    }

    func testStoreRoundTripAndReset() {
        let store = AppSettingsStore(userDefaults: userDefaults)
        XCTAssertEqual(store.load(), .default)

        var custom = AppSettings.default
        custom.holdKey = .space
        custom.holdDuration = 5.0
        custom.defaultDuration = .twoMinutes
        custom.unlockShortcut = UnlockShortcut(keyCode: .k, modifiers: [.control, .shift])
        custom.keepDisplayAwake = false

        store.save(custom)
        XCTAssertEqual(store.load(), custom)

        let afterReset = store.reset()
        XCTAssertEqual(afterReset, .default)
        XCTAssertEqual(store.load(), .default)
    }

    func testSanitizeEnforcesAtLeastOneManualUnlockMethod() {
        var broken = AppSettings.default
        broken.holdToUnlockEnabled = false
        broken.shortcutUnlockEnabled = false
        broken.holdDuration = 99.0
        broken.unlockShortcut = UnlockShortcut(keyCode: .u, modifiers: [.command])

        let sanitized = broken.sanitized()
        XCTAssertTrue(sanitized.holdToUnlockEnabled)
        XCTAssertEqual(sanitized.holdDuration, 3.0)
        XCTAssertEqual(sanitized.unlockShortcut, .defaultUnlock)
    }
}
