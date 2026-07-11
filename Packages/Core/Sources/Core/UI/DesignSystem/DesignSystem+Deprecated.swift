import SwiftUI

// Temporary bridge from the legacy `dq*` / `DQSpacing` spelling to the `DesignSystem`
// namespace, so feature modules keep compiling while they migrate. Removed in #100 phase 3.

public extension Color {
    static let dqPrimary = DesignSystem.Color.textPrimary
    static let dqBackground = DesignSystem.Color.background
    static let dqAccent = DesignSystem.Color.textSecondary
    static let dqCheckFill = DesignSystem.Color.checkFill
}

public extension Font {
    static let dqTitle = DesignSystem.Font.title
    static let dqBody = DesignSystem.Font.body
    static let dqCaption = DesignSystem.Font.caption
}

public enum DQSpacing {
    public static let xSmall = DesignSystem.Spacing.xs
    public static let small = DesignSystem.Spacing.sm
    public static let medium = DesignSystem.Spacing.md
    public static let large = DesignSystem.Spacing.lg
    public static let xLarge = DesignSystem.Spacing.xl
    public static let xxLarge = DesignSystem.Spacing.xxl
}
