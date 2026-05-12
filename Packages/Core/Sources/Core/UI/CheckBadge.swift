import SwiftUI

public struct CheckBadge: View {
    public let isChecked: Bool

    public init(isChecked: Bool) {
        self.isChecked = isChecked
    }

    public var body: some View {
        ZStack {
            Circle()
                .fill(isChecked ? Color.dqCheckFill : Color.dqBackground)
                .overlay(Circle().stroke(Color.dqPrimary, lineWidth: 2))
            if isChecked {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.dqPrimary)
            }
        }
        .frame(width: 28, height: 28)
    }
}

#Preview {
    VStack(spacing: 16) {
        Text("Daily Quest")
            .font(.dqTitle)
            .foregroundStyle(Color.dqPrimary)
        Text("Build the habit, one check at a time.")
            .font(.dqBody)
        HStack(spacing: 12) {
            CheckBadge(isChecked: false)
            CheckBadge(isChecked: true)
        }
        Text("Tap to complete")
            .font(.dqCaption)
            .foregroundStyle(Color.dqAccent)
    }
    .padding()
    .background(Color.dqBackground)
}
