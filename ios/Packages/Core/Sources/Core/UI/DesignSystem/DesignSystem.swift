/// Namespace for the app's design tokens.
///
/// Tokens are grouped into the value types ``DesignSystem/Colors``, ``DesignSystem/Fonts``,
/// ``DesignSystem/Spacing``, and ``DesignSystem/Radius``, aggregated into a ``DesignSystem/Theme``
/// and read from the environment via `@Environment(\.theme)`. Colors are defined in code and
/// resolve per interface style (light/dark); fonts are text-style-relative (Dynamic Type preserved).
public enum DesignSystem {}
