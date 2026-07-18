import SwiftUI
import UIKit

public extension DesignSystem {
    /// Semantic color roles for a theme. Each role is defined in code (see
    /// ``DesignSystem/Colors/default``) and carries its own light and dark value.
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
    /// The app's default palette — one value per role per appearance.
    static let `default` = DesignSystem.Colors(
        textPrimary: .dynamic(light: 0x2B3440, dark: 0xF4F6F8),
        textSecondary: .dynamic(light: 0x6B7683, dark: 0x8A93A0),
        background: .dynamic(light: 0xFAF7F2, dark: 0x14171C),
        checkFill: .dynamic(light: 0x52B583, dark: 0x52B583),
        accent: .dynamic(light: 0xF26834, dark: 0xF26834),
        error: .dynamic(light: 0xD64545, dark: 0xF26D6D)
    )
}

extension Color {
    /// A color that resolves per interface style, the way an asset-catalog color with a
    /// Dark appearance does. Resolution happens at render time, so it tracks live
    /// appearance changes instead of freezing whatever style was active at launch.
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    /// Builds an opaque sRGB color from a `0xRRGGBB` literal.
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}
