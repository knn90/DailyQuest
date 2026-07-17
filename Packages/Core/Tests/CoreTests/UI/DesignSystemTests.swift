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

    // Every backing asset must resolve at runtime — a typo'd name would compile and then
    // render nothing, since SwiftUI.Color(_:bundle:) fails silently.
    @Test(arguments: ["DQPrimary", "DQTextSecondary", "DQAccent", "DQBackground", "DQCheckFill", "DQError"])
    func colorAssetResolves(_ name: String) {
        #expect(
            UIColor(named: name, in: DesignSystem.resourceBundle, compatibleWith: nil) != nil,
            "missing color asset \(name)"
        )
    }
}
