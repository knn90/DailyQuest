import SwiftUI
import Testing
import UIKit
@testable import Core

@Suite struct DesignSystemTests {
    @Test func spacingScaleValues() {
        #expect(DesignSystem.Spacing.xs == 4)
        #expect(DesignSystem.Spacing.sm == 8)
        #expect(DesignSystem.Spacing.md == 12)
        #expect(DesignSystem.Spacing.lg == 16)
        #expect(DesignSystem.Spacing.xl == 24)
        #expect(DesignSystem.Spacing.xxl == 32)
    }

    @Test func radiusScaleValues() {
        #expect(DesignSystem.Radius.small == 3)
        #expect(DesignSystem.Radius.card == 12)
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

    @Test func fontAccessorsResolve() {
        _ = DesignSystem.Font.largeTitle
        _ = DesignSystem.Font.title
        _ = DesignSystem.Font.headline
        _ = DesignSystem.Font.body
        _ = DesignSystem.Font.bodyEmphasized
        _ = DesignSystem.Font.caption
        _ = DesignSystem.Font.footnote
    }
}
