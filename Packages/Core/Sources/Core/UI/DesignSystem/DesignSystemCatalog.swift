import SwiftUI

#if DEBUG
/// Living catalog of the design system — swatches, type ramp, spacing and radius specimens.
/// Use the preview to eyeball tokens in light and dark.
private struct DesignSystemCatalog: View {
    private let colors: [(String, Color)] = [
        ("textPrimary", DesignSystem.Color.textPrimary),
        ("textSecondary", DesignSystem.Color.textSecondary),
        ("background", DesignSystem.Color.background),
        ("checkFill", DesignSystem.Color.checkFill),
        ("accent", DesignSystem.Color.accent),
        ("error", DesignSystem.Color.error),
    ]

    private let fonts: [(String, Font)] = [
        ("largeTitle", DesignSystem.Font.largeTitle),
        ("title", DesignSystem.Font.title),
        ("headline", DesignSystem.Font.headline),
        ("body", DesignSystem.Font.body),
        ("bodyEmphasized", DesignSystem.Font.bodyEmphasized),
        ("caption", DesignSystem.Font.caption),
        ("footnote", DesignSystem.Font.footnote),
    ]

    private let spacings: [(String, CGFloat)] = [
        ("xs", DesignSystem.Spacing.xs), ("sm", DesignSystem.Spacing.sm),
        ("md", DesignSystem.Spacing.md), ("lg", DesignSystem.Spacing.lg),
        ("xl", DesignSystem.Spacing.xl), ("xxl", DesignSystem.Spacing.xxl),
    ]

    private let radii: [(String, CGFloat)] = [
        ("small", DesignSystem.Radius.small), ("card", DesignSystem.Radius.card),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                section("Colors") {
                    ForEach(colors, id: \.0) { name, color in
                        HStack(spacing: DesignSystem.Spacing.md) {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.small, style: .continuous)
                                .fill(color)
                                .frame(width: 44, height: 28)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.small, style: .continuous)
                                        .stroke(DesignSystem.Color.textSecondary.opacity(0.2), lineWidth: 1)
                                )
                            Text(name).font(DesignSystem.Font.body)
                        }
                    }
                }

                section("Typography") {
                    ForEach(fonts, id: \.0) { name, font in
                        Text(name).font(font)
                    }
                }

                section("Spacing") {
                    ForEach(spacings, id: \.0) { name, value in
                        HStack(spacing: DesignSystem.Spacing.md) {
                            Rectangle()
                                .fill(DesignSystem.Color.accent)
                                .frame(width: value, height: 16)
                            Text("\(name) · \(Int(value))pt").font(DesignSystem.Font.caption)
                        }
                    }
                }

                section("Radius") {
                    ForEach(radii, id: \.0) { name, value in
                        HStack(spacing: DesignSystem.Spacing.md) {
                            RoundedRectangle(cornerRadius: value, style: .continuous)
                                .fill(DesignSystem.Color.checkFill)
                                .frame(width: 64, height: 40)
                            Text("\(name) · \(Int(value))pt").font(DesignSystem.Font.caption)
                        }
                    }
                }
            }
            .padding(DesignSystem.Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(DesignSystem.Color.background)
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text(title)
                .font(DesignSystem.Font.headline)
                .foregroundStyle(DesignSystem.Color.textPrimary)
            content()
        }
    }
}

#Preview("Design System") {
    DesignSystemCatalog()
}
#endif
