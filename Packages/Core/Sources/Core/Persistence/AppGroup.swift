import Foundation

/// The App Group shared between the app and future out-of-process surfaces (widgets, extensions).
/// Single source of truth for the group identifier and its shared `UserDefaults` suite, so the
/// SwiftData container, preferences store, and app `@AppStorage` never drift onto different domains.
///
/// Data only *shares* across processes once the App Group entitlement is present on the target;
/// without it `UserDefaults(suiteName:)` still succeeds but is backed by a process-local domain.
public enum AppGroup {
    public static let identifier = "group.co.kndev.DailyQuest"

    // Computed rather than `static let`: `UserDefaults` is not `Sendable`, so a stored static would
    // need `nonisolated(unsafe)` under Swift 6 strict concurrency. Every `UserDefaults(suiteName:)`
    // for the same suite shares one backing store, so a fresh wrapper per access is harmless.
    // Force-unwrap: `suiteName:` only returns nil for the bundle id / global domain — never for a
    // `group.` identifier — so a nil here is a programmer error in `identifier`, not a runtime state.
    public static var userDefaults: UserDefaults {
        UserDefaults(suiteName: identifier)!
    }
}
