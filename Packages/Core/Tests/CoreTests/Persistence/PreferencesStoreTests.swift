import Testing
import Foundation
@testable import Core

@Suite("UserDefaultsPreferencesStore")
struct PreferencesStoreTests {
    private func makeDefaults(_ suite: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test("hasOnboarded defaults to false when unset")
    func defaultsToFalse() {
        let store = UserDefaultsPreferencesStore(defaults: makeDefaults(#function))
        #expect(store.hasOnboarded == false)
    }

    @Test("setHasOnboarded(true) persists and reads back as true across store instances")
    func persistsTrue() {
        let defaults = makeDefaults(#function)
        UserDefaultsPreferencesStore(defaults: defaults).setHasOnboarded(true)
        #expect(UserDefaultsPreferencesStore(defaults: defaults).hasOnboarded == true)
    }

    // The changed behavior in this PR: the default init targets the shared App Group suite, not
    // `.standard`. Assert on a throwaway key so we never touch the real `hasOnboarded` value.
    @Test("default init targets the shared App Group suite")
    func defaultInitUsesSharedSuite() {
        let key = "PreferencesStoreTests.\(UUID().uuidString)"
        let store = UserDefaultsPreferencesStore()
        defer { store.defaults.removeObject(forKey: key) }

        store.defaults.set(true, forKey: key)

        // A fresh handle on the same suite sees the write; `.standard` does not.
        #expect(UserDefaults(suiteName: AppGroup.identifier)?.bool(forKey: key) == true)
        #expect(UserDefaults.standard.object(forKey: key) == nil)
    }
}
