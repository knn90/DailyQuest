import Core
import SwiftUI

enum OnboardingFlag {
    static let key = UserDefaultsPreferencesStore.Key.hasOnboarded
}

struct RootCoordinator: View {
    let viewFactory: ViewFactory
    // Store resolves from `.defaultAppStorage(_:)` set at the composition root (DailyQuestApp),
    // so previews/tests can substitute an isolated suite without touching this declaration.
    @AppStorage(OnboardingFlag.key) private var hasOnboarded: Bool = false

    var body: some View {
        Group {
            if hasOnboarded {
                MainTabView(viewFactory: viewFactory)
            } else {
                viewFactory.makeOnboardingView(onFinish: { hasOnboarded = true })
            }
        }
    }
}

// Isolated throwaway suites so previews neither read nor mutate the real shared App Group store.
// Gated to DEBUG: `ViewFactory.preview` is a DEBUG-only helper, and #Preview bodies otherwise
// compile in Release (ENABLE_PREVIEWS=YES), breaking the Release build.
#if DEBUG
#Preview("First run") {
    let defaults = UserDefaults(suiteName: "preview.RootCoordinator.firstRun")!
    defaults.removePersistentDomain(forName: "preview.RootCoordinator.firstRun")
    return RootCoordinator(viewFactory: .preview)
        .defaultAppStorage(defaults)
}

#Preview("Returning") {
    let defaults = UserDefaults(suiteName: "preview.RootCoordinator.returning")!
    defaults.removePersistentDomain(forName: "preview.RootCoordinator.returning")
    defaults.set(true, forKey: OnboardingFlag.key)
    return RootCoordinator(viewFactory: .preview)
        .defaultAppStorage(defaults)
}
#endif
