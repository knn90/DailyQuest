import Core
import SwiftUI

struct OnboardingFlowView: View {
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: DQSpacing.xLarge) {
            Spacer()
            Text("Daily Quest")
                .font(.dqTitle)
                .foregroundStyle(Color.dqPrimary)
            Text("Build the habit, one check at a time.")
                .font(.dqBody)
                .foregroundStyle(Color.dqAccent)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
            Button("Get started", action: onFinish)
                .font(.dqBody)
                .padding(.horizontal, DQSpacing.xxLarge)
                .padding(.vertical, DQSpacing.medium)
                .background(Color.dqPrimary)
                .foregroundStyle(Color.dqBackground)
                .clipShape(Capsule())
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.dqBackground)
    }
}

#Preview {
    OnboardingFlowView(onFinish: {})
}
