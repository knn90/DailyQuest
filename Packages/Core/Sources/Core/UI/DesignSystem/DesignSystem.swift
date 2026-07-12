import Foundation

/// Namespace for the app's design tokens.
///
/// Tokens are grouped into the value types ``DesignSystem/Colors``, ``DesignSystem/Fonts``,
/// ``DesignSystem/Spacing``, and ``DesignSystem/Radius``, aggregated into a ``DesignSystem/Theme``
/// and read from the environment via `@Environment(\.theme)`. Colors are backed by the asset
/// catalog (free light/dark); fonts are text-style-relative (Dynamic Type preserved).
public enum DesignSystem {
    /// Resource bundle backing the token color assets. Internal seam so tests can verify
    /// the stringly-typed asset names resolve (a typo would otherwise fail silently at runtime).
    static let resourceBundle = Bundle.module
}
