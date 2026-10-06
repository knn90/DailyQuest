import CoreGraphics

public extension DesignSystem {
    /// Spacing scale for a theme, on a 4-pt grid.
    struct Spacing: Sendable, Equatable {
        public let xs: CGFloat
        public let sm: CGFloat
        public let md: CGFloat
        public let lg: CGFloat
        public let xl: CGFloat
        public let xxl: CGFloat

        public init(xs: CGFloat, sm: CGFloat, md: CGFloat, lg: CGFloat, xl: CGFloat, xxl: CGFloat) {
            self.xs = xs
            self.sm = sm
            self.md = md
            self.lg = lg
            self.xl = xl
            self.xxl = xxl
        }
    }
}

public extension DesignSystem.Spacing {
    /// 4 · 8 · 12 · 16 · 24 · 32 pt.
    static let `default` = DesignSystem.Spacing(xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32)
}
