import Testing
import Foundation
@testable import Core

@Suite("UserDefaultsPreferencesStore")
struct UserDefaultsPreferencesStoreTests {
    @Test("hasOnboarded defaults to false when unset")
    func defaultsToFalse() {
        let sut = makeSUT(defaults: makeDefaults(#function))

        let hasOnboarded = sut.hasOnboarded

        #expect(hasOnboarded == false)
    }

    @Test("setHasOnboarded(true) persists and reads back as true across store instances")
    func persistsTrue() {
        let defaults = makeDefaults(#function)
        let sut = makeSUT(defaults: defaults)

        sut.setHasOnboarded(true)

        #expect(UserDefaultsPreferencesStore(defaults: defaults).hasOnboarded == true)
    }

    // The changed behavior in this PR: the default init targets the shared App Group suite, not
    // `.standard`. Assert on a throwaway key so we never touch the real `hasOnboarded` value.
    @Test("default init targets the shared App Group suite")
    func defaultInitUsesSharedSuite() {
        let key = "PreferencesStoreTests.\(UUID().uuidString)"
        let sut = makeSUT()
        defer { sut.defaults.removeObject(forKey: key) }

        sut.defaults.set(true, forKey: key)

        // A fresh handle on the same suite sees the write; `.standard` does not.
        #expect(UserDefaults(suiteName: AppGroup.identifier)?.bool(forKey: key) == true)
        #expect(UserDefaults.standard.object(forKey: key) == nil)
    }

    // MARK: - Helpers

    /// `nil` builds the store through its default init, which is what `defaultInitUsesSharedSuite` pins.
    private func makeSUT(defaults: UserDefaults? = nil) -> UserDefaultsPreferencesStore {
        guard let defaults else { return UserDefaultsPreferencesStore() }
        return UserDefaultsPreferencesStore(defaults: defaults)
    }

    private func makeDefaults(_ suite: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }
}
