import SwiftUI

extension DesignSystem {
    /// Semantic color roles, backed by the asset catalog (each has a light + dark variant).
    /// `SwiftUI.Color` is fully qualified to avoid clashing with this enum's own name.
    public enum Color {
        /// Primary foreground / brand ink.
        public static let textPrimary = SwiftUI.Color("DQPrimary", bundle: .module)
        /// Muted / secondary foreground text.
        public static let textSecondary = SwiftUI.Color("DQAccent", bundle: .module)
        /// App background.
        public static let background = SwiftUI.Color("DQBackground", bundle: .module)
        /// Fill tint for completion / check surfaces.
        public static let checkFill = SwiftUI.Color("DQCheckFill", bundle: .module)
        /// Brand accent for interactive fills (shares the `textPrimary` asset).
        public static let accent = SwiftUI.Color("DQPrimary", bundle: .module)
        /// Error / failure state.
        public static let error = SwiftUI.Color("DQError", bundle: .module)
    }
}
