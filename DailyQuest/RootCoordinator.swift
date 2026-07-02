import Core
import SwiftUI

enum OnboardingFlag {
    static let key = UserDefaultsPreferencesStore.Key.hasOnboarded
}

struct RootCoordinator: View {
    let viewFactory: ViewFactory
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

#Preview("First run") {
    let defaults = UserDefaults.standard
    defaults.set(false, forKey: OnboardingFlag.key)
    return RootCoordinator(viewFactory: .preview)
}

#Preview("Returning") {
    let defaults = UserDefaults.standard
    defaults.set(true, forKey: OnboardingFlag.key)
    return RootCoordinator(viewFactory: .preview)
}
