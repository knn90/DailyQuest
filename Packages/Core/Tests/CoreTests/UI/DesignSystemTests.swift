import SwiftUI
import Testing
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

    // Compile-level: referencing every accessor proves the public API surface exists.
    @Test func colorAccessorsResolve() {
        _ = DesignSystem.Color.textPrimary
        _ = DesignSystem.Color.textSecondary
        _ = DesignSystem.Color.background
        _ = DesignSystem.Color.checkFill
        _ = DesignSystem.Color.accent
        _ = DesignSystem.Color.error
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
