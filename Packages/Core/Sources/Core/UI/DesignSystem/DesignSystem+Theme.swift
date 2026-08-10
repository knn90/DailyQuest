import SwiftUI

public extension DesignSystem {
    /// A complete set of design tokens. Injected through the SwiftUI environment
    /// (`@Environment(\.theme)`) so a subtree can be re-themed without touching call sites.
    struct Theme: Sendable, Equatable {
        public let colors: Colors
        public let fonts: Fonts
        public let spacing: Spacing
        public let radius: Radius
        public let opacities: Opacities

        public init(
            colors: Colors,
            fonts: Fonts,
            spacing: Spacing,
            radius: Radius,
            opacities: Opacities = .default
        ) {
            self.colors = colors
            self.fonts = fonts
            self.spacing = spacing
            self.radius = radius
            self.opacities = opacities
        }
    }
}

public extension DesignSystem.Theme {
    /// The app's default theme — the values used before theming was injectable.
    static let `default` = DesignSystem.Theme(
        colors: .default,
        fonts: .default,
        spacing: .default,
        radius: .default,
        opacities: .default
    )
}

public extension EnvironmentValues {
    /// The active design-system theme. Defaults to ``DesignSystem/Theme/default`` everywhere,
    /// so no root wiring is needed; override a subtree with `.environment(\.theme, someTheme)`.
    @Entry var theme: DesignSystem.Theme = .default
}
