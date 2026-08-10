import CoreGraphics

public extension DesignSystem {
    /// Opacities that carry meaning and appear at more than one call site.
    ///
    /// Deliberately small: one-off tints (the nudge banner, the muted streak badge, the heatmap's
    /// two empty-cell shades) stay inline at their single call site rather than becoming tokens
    /// nothing else reads. These three are the values that had already drifted apart by hand.
    struct Opacities: Sendable, Equatable {
        /// Hairline that separates a card from the page it shares a fill with.
        public let hairline: CGFloat
        /// Hairline for a surface that is deliberately not in play (drawn dashed).
        public let hairlineDashed: CGFloat
        /// Tonal fill behind a surface that reports completion.
        public let tonalFill: CGFloat

        public init(hairline: CGFloat, hairlineDashed: CGFloat, tonalFill: CGFloat) {
            self.hairline = hairline
            self.hairlineDashed = hairlineDashed
            self.tonalFill = tonalFill
        }
    }
}

public extension DesignSystem.Opacities {
    /// 20% · 40% · 40%.
    static let `default` = DesignSystem.Opacities(hairline: 0.2, hairlineDashed: 0.4, tonalFill: 0.4)
}
