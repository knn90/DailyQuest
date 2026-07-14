import Testing
import Foundation
@testable import Core

@Suite("AppGroup")
struct AppGroupTests {
    // Guards the single-source group id against silent drift: it must match the
    // `com.apple.security.application-groups` value in DailyQuest.entitlements exactly, or
    // the store/preferences quietly stop sharing across processes.
    @Test("identifier matches the entitlement's group id")
    func identifierIsStable() {
        #expect(AppGroup.identifier == "group.co.kndev.DailyQuest")
    }

    @Test("userDefaults resolves the shared suite, not the standard domain")
    func userDefaultsIsSharedSuite() {
        #expect(AppGroup.userDefaults !== UserDefaults.standard)
    }
}
