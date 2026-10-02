import Testing
import Foundation
@testable import Core

@Suite("AppGroup")
struct AppGroupTests {
    // Tripwire, not a live guard: this literal duplicates the id so any change forces a conscious
    // edit here — and the reviewer is reminded to update DailyQuest.entitlements in the same commit
    // (the entitlement is the actual cross-process contract; nothing here reads that file).
    @Test("identifier is the expected group id")
    func identifierIsStable() {
        #expect(AppGroup.identifier == "group.co.kndev.DailyQuest")
    }

    // `!== .standard` can't catch the real drift mode (a missing entitlement yields a non-nil,
    // unshared suite), so prove domain separation behaviorally instead: a value written through the
    // group suite must NOT be visible in the standard domain.
    @Test("userDefaults writes to a domain separate from .standard")
    func userDefaultsIsSeparateDomain() {
        let sut = makeSUT()
        let key = "AppGroupTests.\(UUID().uuidString)"
        defer { sut.removeObject(forKey: key) }

        sut.set(true, forKey: key)

        #expect(UserDefaults.standard.object(forKey: key) == nil)
        #expect(sut.bool(forKey: key))
    }

    // MARK: - Helpers

    private func makeSUT() -> UserDefaults {
        AppGroup.userDefaults
    }
}
