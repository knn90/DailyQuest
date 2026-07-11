import SwiftUI

public struct CheckBadge: View {
    public let isChecked: Bool

    public init(isChecked: Bool) {
        self.isChecked = isChecked
    }

    public var body: some View {
        ZStack {
            Circle()
                .fill(isChecked ? DesignSystem.Color.checkFill : DesignSystem.Color.background)
                .overlay(Circle().stroke(DesignSystem.Color.textPrimary, lineWidth: 2))
            if isChecked {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DesignSystem.Color.textPrimary)
            }
        }
        .frame(width: 28, height: 28)
    }
}

#Preview {
    HStack(spacing: DesignSystem.Spacing.md) {
        CheckBadge(isChecked: false)
        CheckBadge(isChecked: true)
    }
    .padding()
    .background(DesignSystem.Color.background)
}
