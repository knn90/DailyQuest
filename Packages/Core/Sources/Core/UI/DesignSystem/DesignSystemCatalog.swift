import SwiftUI

#if DEBUG
/// Living catalog of the design system — swatches, type ramp, spacing and radius specimens.
/// Reads the active theme from the environment; use the preview to eyeball tokens in light and dark.
private struct DesignSystemCatalog: View {
    @Environment(\.theme) private var theme

    private var colors: [(String, Color)] {
        [
            ("textPrimary", theme.colors.textPrimary),
            ("textSecondary", theme.colors.textSecondary),
            ("background", theme.colors.background),
            ("checkFill", theme.colors.checkFill),
            ("accent", theme.colors.accent),
            ("error", theme.colors.error),
        ]
    }

    private var fonts: [(String, Font)] {
        [
            ("largeTitle", theme.fonts.largeTitle),
            ("title", theme.fonts.title),
            ("headline", theme.fonts.headline),
            ("body", theme.fonts.body),
            ("bodyEmphasized", theme.fonts.bodyEmphasized),
            ("caption", theme.fonts.caption),
            ("footnote", theme.fonts.footnote),
        ]
    }

    private var spacings: [(String, CGFloat)] {
        [
            ("xs", theme.spacing.xs), ("sm", theme.spacing.sm),
            ("md", theme.spacing.md), ("lg", theme.spacing.lg),
            ("xl", theme.spacing.xl), ("xxl", theme.spacing.xxl),
        ]
    }

    private var radii: [(String, CGFloat)] {
        [("small", theme.radius.small), ("card", theme.radius.card)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.xl) {
                section("Colors") {
                    ForEach(colors, id: \.0) { name, color in
                        HStack(spacing: theme.spacing.md) {
                            RoundedRectangle(cornerRadius: theme.radius.small, style: .continuous)
                                .fill(color)
                                .frame(width: 44, height: 28)
                                .overlay(
                                    RoundedRectangle(cornerRadius: theme.radius.small, style: .continuous)
                                        .stroke(theme.colors.textSecondary.opacity(theme.opacities.hairline), lineWidth: 1)
                                )
                            Text(name).font(theme.fonts.body)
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
                        HStack(spacing: theme.spacing.md) {
                            Rectangle()
                                .fill(theme.colors.accent)
                                .frame(width: value, height: 16)
                            Text("\(name) · \(Int(value))pt").font(theme.fonts.caption)
                        }
                    }
                }

                section("Radius") {
                    ForEach(radii, id: \.0) { name, value in
                        HStack(spacing: theme.spacing.md) {
                            RoundedRectangle(cornerRadius: value, style: .continuous)
                                .fill(theme.colors.checkFill)
                                .frame(width: 64, height: 40)
                            Text("\(name) · \(Int(value))pt").font(theme.fonts.caption)
                        }
                    }
                }

                section("Surfaces") {
                    Text("cardSurface()")
                        .font(theme.fonts.caption)
                        .padding(theme.spacing.md)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardSurface()
                    Text("cardSurface(dashed: true)")
                        .font(theme.fonts.caption)
                        .padding(theme.spacing.md)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardSurface(dashed: true)
                    Text("tonalFill · \(Int(theme.opacities.tonalFill * 100))%")
                        .font(theme.fonts.caption)
                        .padding(theme.spacing.md)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                                .fill(theme.colors.checkFill.opacity(theme.opacities.tonalFill))
                        )
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(theme.colors.background)
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            Text(title)
                .font(theme.fonts.headline)
                .foregroundStyle(theme.colors.textPrimary)
            content()
        }
    }
}

#Preview("Design System") {
    DesignSystemCatalog()
}
#endif
