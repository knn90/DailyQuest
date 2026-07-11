import CoreGraphics

extension DesignSystem {
    /// Spacing scale on a 4-pt grid. Use instead of hard-coded paddings/spacings.
    public enum Spacing {
        /// 4 pt
        public static let xs: CGFloat = 4
        /// 8 pt
        public static let sm: CGFloat = 8
        /// 12 pt
        public static let md: CGFloat = 12
        /// 16 pt
        public static let lg: CGFloat = 16
        /// 24 pt
        public static let xl: CGFloat = 24
        /// 32 pt
        public static let xxl: CGFloat = 32
    }
}
