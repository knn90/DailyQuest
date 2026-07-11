import SwiftUI

extension DesignSystem {
    /// Semantic color roles, backed by the asset catalog (each has a light + dark variant).
    /// `SwiftUI.Color` is fully qualified to avoid clashing with this enum's own name.
    ///
    /// Assets keep their historical names, so role and asset names differ — edit the *mapped*
    /// asset to recolor a role:
    /// `textPrimary` & `accent` → `DQPrimary` · `textSecondary` → `DQAccent` ·
    /// `background` → `DQBackground` · `checkFill` → `DQCheckFill` · `error` → `DQError`.
    public enum Color {
        /// Primary foreground / brand ink.
        public static let textPrimary = SwiftUI.Color("DQPrimary", bundle: .module)
        /// Secondary / supporting foreground text.
        public static let textSecondary = SwiftUI.Color("DQAccent", bundle: .module)
        /// App background.
        public static let background = SwiftUI.Color("DQBackground", bundle: .module)
        /// Fill tint for completion / check surfaces.
        public static let checkFill = SwiftUI.Color("DQCheckFill", bundle: .module)
        /// Brand accent for interactive fills/strokes (shares the `textPrimary` asset until it needs to diverge).
        public static let accent = SwiftUI.Color("DQPrimary", bundle: .module)
        /// Error / failure state.
        public static let error = SwiftUI.Color("DQError", bundle: .module)
    }
}
