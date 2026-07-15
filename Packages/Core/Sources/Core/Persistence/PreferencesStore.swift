import Foundation

/// App-level preferences that outlive a single launch. Kept minimal — onboarding is the only flag today.
public protocol PreferencesStore: Sendable {
    var hasOnboarded: Bool { get }
    func setHasOnboarded(_ value: Bool)
}

public struct UserDefaultsPreferencesStore: PreferencesStore, @unchecked Sendable {
    // Shared with the app's `@AppStorage(OnboardingFlag.key)` reader — same value, same key.
    public enum Key {
        public static let hasOnboarded = "hasOnboarded"
    }

    // `@unchecked Sendable`: `UserDefaults` is thread-safe but not `Sendable`-annotated, and this
    // type holds no mutable state of its own.
    // `internal` (not `private`) so tests can assert the default init targets the shared suite.
    let defaults: UserDefaults

    public init(defaults: UserDefaults = AppGroup.userDefaults) {
        self.defaults = defaults
    }

    public var hasOnboarded: Bool {
        defaults.bool(forKey: Key.hasOnboarded)
    }

    public func setHasOnboarded(_ value: Bool) {
        defaults.set(value, forKey: Key.hasOnboarded)
    }
}
