import CoreGraphics

extension DesignSystem {
    /// Corner-radius scale. Use instead of hard-coded `cornerRadius` values.
    public enum Radius {
        /// 3 pt — small chips / grid cells.
        public static let small: CGFloat = 3
        /// 12 pt — cards, tiles, banners.
        public static let card: CGFloat = 12
    }
}
