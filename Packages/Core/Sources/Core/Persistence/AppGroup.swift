import Foundation

/// The App Group shared between the app and future out-of-process surfaces (widgets, extensions).
/// Single source of truth for the group identifier and its shared `UserDefaults` suite, so the
/// SwiftData container, preferences store, and app `@AppStorage` never drift onto different domains.
///
/// Data only *shares* across processes once the App Group entitlement is present on the target;
/// without it the suite/container silently fall back to the process-local domain.
public enum AppGroup {
    public static let identifier = "group.co.kndev.DailyQuest"

    public static var userDefaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
