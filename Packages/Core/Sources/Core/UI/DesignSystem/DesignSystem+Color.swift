import SwiftUI

public extension DesignSystem {
    /// Semantic color roles for a theme. Backed by the asset catalog (light + dark variants).
    ///
    /// Assets keep their historical names, so role and asset names differ — edit the *mapped*
    /// asset to recolor a role:
    /// `textPrimary` → `DQPrimary` · `textSecondary` → `DQTextSecondary` ·
    /// `background` → `DQBackground` · `checkFill` → `DQCheckFill` ·
    /// `accent` → `DQAccent` · `error` → `DQError`.
    struct Colors: Sendable, Equatable {
        public let textPrimary: Color
        public let textSecondary: Color
        public let background: Color
        public let checkFill: Color
        public let accent: Color
        public let error: Color

        public init(
            textPrimary: Color,
            textSecondary: Color,
            background: Color,
            checkFill: Color,
            accent: Color,
            error: Color
        ) {
            self.textPrimary = textPrimary
            self.textSecondary = textSecondary
            self.background = background
            self.checkFill = checkFill
            self.accent = accent
            self.error = error
        }
    }
}

public extension DesignSystem.Colors {
    /// The app's default palette.
    static let `default` = DesignSystem.Colors(
        textPrimary: Color("DQPrimary", bundle: .module),
        textSecondary: Color("DQTextSecondary", bundle: .module),
        background: Color("DQBackground", bundle: .module),
        checkFill: Color("DQCheckFill", bundle: .module),
        accent: Color("DQAccent", bundle: .module),
        error: Color("DQError", bundle: .module)
    )
}
