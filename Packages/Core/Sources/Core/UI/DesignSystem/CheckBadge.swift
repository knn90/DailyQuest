import SwiftUI

public struct CheckBadge: View {
    public let isChecked: Bool
    @Environment(\.theme) private var theme

    public init(isChecked: Bool) {
        self.isChecked = isChecked
    }

    public var body: some View {
        ZStack {
            Circle()
                .fill(isChecked ? theme.colors.checkFill : theme.colors.background)
                .overlay(Circle().stroke(theme.colors.textPrimary, lineWidth: 2))
            if isChecked {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(theme.colors.textPrimary)
            }
        }
        .frame(width: 28, height: 28)
    }
}

#Preview {
    HStack(spacing: DesignSystem.Spacing.default.md) {
        CheckBadge(isChecked: false)
        CheckBadge(isChecked: true)
    }
    .padding()
    .background(DesignSystem.Colors.default.background)
}
