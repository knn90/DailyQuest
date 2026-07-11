import SwiftUI

extension DesignSystem {
    /// Typographic roles in SF Rounded. Text-style-relative so Dynamic Type keeps scaling.
    /// `SwiftUI.Font` is fully qualified to avoid clashing with this enum's own name.
    public enum Font {
        public static let largeTitle = SwiftUI.Font.system(.largeTitle, design: .rounded, weight: .bold)
        public static let title = SwiftUI.Font.system(.title, design: .rounded, weight: .semibold)
        public static let headline = SwiftUI.Font.system(.headline, design: .rounded, weight: .semibold)
        public static let body = SwiftUI.Font.system(.body, design: .rounded)
        public static let bodyEmphasized = SwiftUI.Font.system(.body, design: .rounded, weight: .semibold)
        public static let caption = SwiftUI.Font.system(.caption, design: .rounded)
        public static let footnote = SwiftUI.Font.system(.footnote, design: .rounded)
    }
}
