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

    // Every backing asset must resolve at runtime — a typo'd name would compile and then
    // render nothing, since SwiftUI.Color(_:bundle:) fails silently.
    @Test(arguments: ["DQPrimary", "DQAccent", "DQBackground", "DQCheckFill", "DQError"])
    func colorAssetResolves(_ name: String) {
        #expect(
            UIColor(named: name, in: DesignSystem.resourceBundle, compatibleWith: nil) != nil,
            "missing color asset \(name)"
        )
    }
}
