import SwiftUI

public extension DesignSystem {
    /// Typographic roles for a theme. SF Rounded, text-style-relative so Dynamic Type scales.
    struct Fonts: Sendable, Equatable {
        public let largeTitle: Font
        public let title: Font
        public let headline: Font
        public let body: Font
        public let bodyEmphasized: Font
        public let caption: Font
        public let footnote: Font

        public init(
            largeTitle: Font,
            title: Font,
            headline: Font,
            body: Font,
            bodyEmphasized: Font,
            caption: Font,
            footnote: Font
        ) {
            self.largeTitle = largeTitle
            self.title = title
            self.headline = headline
            self.body = body
            self.bodyEmphasized = bodyEmphasized
            self.caption = caption
            self.footnote = footnote
        }
    }
}

public extension DesignSystem.Fonts {
    static let `default` = DesignSystem.Fonts(
        largeTitle: .system(.largeTitle, design: .rounded, weight: .bold),
        title: .system(.title, design: .rounded, weight: .semibold),
        headline: .system(.headline, design: .rounded, weight: .semibold),
        body: .system(.body, design: .rounded),
        bodyEmphasized: .system(.body, design: .rounded, weight: .semibold),
        caption: .system(.caption, design: .rounded),
        footnote: .system(.footnote, design: .rounded)
    )
}
