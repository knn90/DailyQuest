import SwiftUI
import Testing
import UIKit
@testable import Core

@Suite struct DesignSystemTests {
    private let theme = DesignSystem.Theme.default

    @Test func spacingScaleValues() {
        #expect(theme.spacing.xs == 4)
        #expect(theme.spacing.sm == 8)
        #expect(theme.spacing.md == 12)
        #expect(theme.spacing.lg == 16)
        #expect(theme.spacing.xl == 24)
        #expect(theme.spacing.xxl == 32)
    }

    @Test func radiusScaleValues() {
        #expect(theme.radius.small == 3)
        #expect(theme.radius.card == 12)
    }

    // Pins the values DESIGN.md's Same-Paper Rule names. These had already drifted apart by hand
    // (a 30% hairline in onboarding against 20% everywhere else) before they were tokenised.
    @Test func opacityValues() {
        #expect(theme.opacities.hairline == 0.2)
        #expect(theme.opacities.hairlineDashed == 0.4)
        #expect(theme.opacities.tonalFill == 0.4)
    }

    // Exercises the actual injectable seam: the environment key defaults to `.default`
    // and an override round-trips through it (also covers Theme's Equatable conformance).
    @Test func themeEnvironmentDefaultsAndOverrides() {
        var environment = EnvironmentValues()
        #expect(environment.theme == .default)

        let custom = DesignSystem.Theme(
            colors: .default,
            fonts: .default,
            spacing: DesignSystem.Spacing(xs: 1, sm: 2, md: 3, lg: 4, xl: 5, xxl: 6),
            radius: .default
        )
        environment.theme = custom
        #expect(environment.theme == custom)
        #expect(environment.theme.spacing.lg == 4)
    }

    // Pins the palette to the design spec in BOTH appearances. A wrong channel, or a role
    // that lost its dark variant and silently resolves to its light value, fails here
    // instead of only being visible by eye in a dark-mode build.
    @Test func paletteResolvesToDesignPaletteInBothAppearances() {
        let expected: [(role: String, color: Color, light: UInt32, dark: UInt32)] = [
            ("textPrimary", theme.colors.textPrimary, 0x2B3440, 0xF4F6F8),
            ("textSecondary", theme.colors.textSecondary, 0x6B7683, 0x8A93A0),
            ("background", theme.colors.background, 0xFAF7F2, 0x14171C),
            ("checkFill", theme.colors.checkFill, 0x52B583, 0x52B583),
            ("accent", theme.colors.accent, 0xF26834, 0xF26834),
            ("error", theme.colors.error, 0xD64545, 0xF26D6D),
        ]

        for (role, color, light, dark) in expected {
            #expect(UIColor(color).rgb(in: .light) == light, "\(role) light")
            #expect(UIColor(color).rgb(in: .dark) == dark, "\(role) dark")
        }
    }
}

private extension UIColor {
    /// Resolves this color for `style` and packs it back into a `0xRRGGBB` literal.
    func rgb(in style: UIUserInterfaceStyle) -> UInt32 {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
            .getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let channel = { (value: CGFloat) in UInt32((value * 255).rounded()) }
        return channel(red) << 16 | channel(green) << 8 | channel(blue)
    }
}
