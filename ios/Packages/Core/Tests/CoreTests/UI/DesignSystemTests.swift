import SwiftUI
import Testing
import UIKit
@testable import Core

@Suite("DesignSystem")
struct DesignSystemTests {
    @Test("the default spacing scale runs 4, 8, 12, 16, 24, 32")
    func spacingScaleValues() {
        let sut = makeSUT()

        #expect(sut.spacing.xs == 4)
        #expect(sut.spacing.sm == 8)
        #expect(sut.spacing.md == 12)
        #expect(sut.spacing.lg == 16)
        #expect(sut.spacing.xl == 24)
        #expect(sut.spacing.xxl == 32)
    }

    @Test("the default radii are 3 for small and 12 for cards")
    func radiusScaleValues() {
        let sut = makeSUT()

        #expect(sut.radius.small == 3)
        #expect(sut.radius.card == 12)
    }

    // Pins the values DESIGN.md's Same-Paper Rule names. These had already drifted apart by hand
    // (a 30% hairline in onboarding against 20% everywhere else) before they were tokenised.
    @Test("the default opacities match the Same-Paper Rule")
    func opacityValues() {
        let sut = makeSUT()

        #expect(sut.opacities.hairline == 0.2)
        #expect(sut.opacities.hairlineDashed == 0.4)
        #expect(sut.opacities.tonalFill == 0.4)
    }

    // Exercises the actual injectable seam: the environment key defaults to `.default`
    // and an override round-trips through it (also covers Theme's Equatable conformance).
    @Test("the theme environment value defaults to the default theme and round-trips an override")
    func themeEnvironmentDefaultsAndOverrides() {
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
    @Test("the palette resolves to the design colours in both light and dark appearances")
    func paletteResolvesToDesignPaletteInBothAppearances() {
        let sut = makeSUT()
        let expected: [(role: String, color: Color, light: UInt32, dark: UInt32)] = [
            ("textPrimary", sut.colors.textPrimary, 0x2B3440, 0xF4F6F8),
            ("textSecondary", sut.colors.textSecondary, 0x6B7683, 0x8A93A0),
            ("background", sut.colors.background, 0xFAF7F2, 0x14171C),
            ("checkFill", sut.colors.checkFill, 0x52B583, 0x52B583),
            ("accent", sut.colors.accent, 0xF26834, 0xF26834),
            ("error", sut.colors.error, 0xD64545, 0xF26D6D),
        ]

        for (role, color, light, dark) in expected {
            #expect(UIColor(color).rgb(in: .light) == light, "\(role) light")
            #expect(UIColor(color).rgb(in: .dark) == dark, "\(role) dark")
        }
    }

    // MARK: - Helpers

    private func makeSUT() -> DesignSystem.Theme {
        .default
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
