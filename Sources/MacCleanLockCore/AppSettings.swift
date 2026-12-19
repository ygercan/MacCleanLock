import Foundation

/// User-configurable preferences for MacCleanLock.
public struct AppSettings: Codable, Equatable, Sendable {
    public static let availableHoldDurations: [TimeInterval] = [2.0, 3.0, 5.0]

    public var holdToUnlockEnabled: Bool
    public var holdKey: KeyCode
    public var holdDuration: TimeInterval
    public var shortcutUnlockEnabled: Bool
    public var unlockShortcut: UnlockShortcut
    public var defaultDuration: CleaningDuration
    public var globalLockShortcutEnabled: Bool
    public var globalLockShortcut: UnlockShortcut
    public var keepDisplayAwake: Bool
    public var unlockOnSystemSleep: Bool

    public init(
        holdToUnlockEnabled: Bool = true,
        holdKey: KeyCode = .escape,
        holdDuration: TimeInterval = 3.0,
        shortcutUnlockEnabled: Bool = true,
        unlockShortcut: UnlockShortcut = .defaultUnlock,
        defaultDuration: CleaningDuration = .oneMinute,
        globalLockShortcutEnabled: Bool = true,
        globalLockShortcut: UnlockShortcut = .defaultGlobalLock,
        keepDisplayAwake: Bool = true,
        unlockOnSystemSleep: Bool = true
    ) {
        self.holdToUnlockEnabled = holdToUnlockEnabled
        self.holdKey = holdKey
        self.holdDuration = holdDuration
        self.shortcutUnlockEnabled = shortcutUnlockEnabled
        self.unlockShortcut = unlockShortcut
        self.defaultDuration = defaultDuration
        self.globalLockShortcutEnabled = globalLockShortcutEnabled
        self.globalLockShortcut = globalLockShortcut
        self.keepDisplayAwake = keepDisplayAwake
        self.unlockOnSystemSleep = unlockOnSystemSleep
    }

    public static let `default` = AppSettings()

    /// Ensures settings loaded from storage cannot leave the user without a valid manual unlock method
    /// or with invalid duration/shortcut values.
    public mutating func sanitize() {
        if !KeyCode.selectableHoldKeys.contains(holdKey) {
            holdKey = .escape
        }
        if !Self.availableHoldDurations.contains(holdDuration) {
            holdDuration = 3.0
        }
        if !unlockShortcut.isValid {
            unlockShortcut = .defaultUnlock
        }
        if !globalLockShortcut.isValid {
            globalLockShortcut = .defaultGlobalLock
        }
        if !holdToUnlockEnabled && !shortcutUnlockEnabled {
            holdToUnlockEnabled = true
        }
    }

    /// Returns a sanitized copy of the settings.
    public func sanitized() -> AppSettings {
        var copy = self
        copy.sanitize()
        return copy
    }
}

/// Persists `AppSettings` as JSON in `UserDefaults`.
public final class AppSettingsStore {
    public static let defaultStorageKey = "com.ygercan.maccleanlock.settings"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AppSettingsStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> AppSettings {
        guard let data = userDefaults.data(forKey: storageKey),
              let decoded = try? decoder.decode(AppSettings.self, from: data)
        else {
            return .default
        }
        return decoded.sanitized()
    }

    public func save(_ settings: AppSettings) {
        let sanitized = settings.sanitized()
        if let data = try? encoder.encode(sanitized) {
            userDefaults.set(data, forKey: storageKey)
        }
    }

    public func reset() -> AppSettings {
        userDefaults.removeObject(forKey: storageKey)
        return .default
    }
}
