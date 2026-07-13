import CoreGraphics

public extension DesignSystem {
    /// Corner-radius scale for a theme.
    struct Radius: Sendable, Equatable {
        /// small chips / grid cells.
        public let small: CGFloat
        /// cards, tiles, banners.
        public let card: CGFloat

        public init(small: CGFloat, card: CGFloat) {
            self.small = small
            self.card = card
        }
    }
}

public extension DesignSystem.Radius {
    /// 3 · 12 pt.
    static let `default` = DesignSystem.Radius(small: 3, card: 12)
}
