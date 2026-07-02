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
}
