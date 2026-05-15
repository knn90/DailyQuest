import Core
import SwiftUI

enum OnboardingFlag {
    static let key = "hasOnboarded"
}

struct RootCoordinator: View {
    @AppStorage(OnboardingFlag.key) private var hasOnboarded: Bool = false

    var body: some View {
        Group {
            if hasOnboarded {
                MainTabView()
            } else {
                OnboardingFlowView(onFinish: { hasOnboarded = true })
            }
        }
    }
}

#Preview("First run") {
    let defaults = UserDefaults.standard
    defaults.set(false, forKey: OnboardingFlag.key)
    return RootCoordinator()
}

#Preview("Returning") {
    let defaults = UserDefaults.standard
    defaults.set(true, forKey: OnboardingFlag.key)
    return RootCoordinator()
}
