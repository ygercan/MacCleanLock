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
        XCTAssertFalse(defaults.autoCheckUpdatesWeekly)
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
        custom.autoCheckUpdatesWeekly = true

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

    func testDecodesLegacyV1JSONWithoutWeeklyUpdateKey() throws {
        let legacyJSON = """
        {
          "holdToUnlockEnabled": true,
          "holdKey": \(KeyCode.space.rawValue),
          "holdDuration": 5.0,
          "shortcutUnlockEnabled": true,
          "unlockShortcut": { "keyCode": \(KeyCode.k.rawValue), "modifiers": \(ModifierFlags([.control, .shift]).rawValue) },
          "defaultDuration": "\(CleaningDuration.twoMinutes.rawValue)",
          "globalLockShortcutEnabled": false,
          "globalLockShortcut": { "keyCode": \(KeyCode.l.rawValue), "modifiers": \(ModifierFlags([.control, .option, .command]).rawValue) },
          "keepDisplayAwake": false,
          "unlockOnSystemSleep": true
        }
        """
        let data = try XCTUnwrap(legacyJSON.data(using: .utf8))
        let decoded = try JSONDecoder().decode(AppSettings.self, from: data)

        XCTAssertEqual(decoded.holdKey, .space)
        XCTAssertEqual(decoded.holdDuration, 5.0)
        XCTAssertEqual(decoded.defaultDuration, .twoMinutes)
        XCTAssertFalse(decoded.globalLockShortcutEnabled)
        XCTAssertFalse(decoded.keepDisplayAwake)
        XCTAssertFalse(decoded.autoCheckUpdatesWeekly)
    }
}
