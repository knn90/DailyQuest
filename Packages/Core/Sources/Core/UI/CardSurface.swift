import SwiftUI

/// Draws a card on the same paper as the page it sits on, separated only by a hairline.
///
/// This is the Same-Paper Rule made mechanical: rows and cards never get a fill that differs
/// from the background, so the only way to read them as distinct is the stroke. Passing
/// `dashed: true` marks a surface as deliberately not in play (a habit not scheduled today).
private struct CardSurface: ViewModifier {
    @Environment(\.theme) private var theme
    let dashed: Bool

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                .fill(theme.colors.background)
                .overlay(
                    RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                        .stroke(
                            theme.colors.textSecondary.opacity(
                                dashed ? theme.opacities.hairlineDashed : theme.opacities.hairline
                            ),
                            style: StrokeStyle(lineWidth: 1, dash: dashed ? [4] : [])
                        )
                )
        )
    }
}

public extension View {
    /// The system's standard card: page-coloured fill, 1pt hairline, continuous card radius.
    /// - Parameter dashed: draws the hairline dashed, marking the surface as not in play today.
    func cardSurface(dashed: Bool = false) -> some View {
        modifier(CardSurface(dashed: dashed))
    }
}

#if DEBUG
#Preview {
    VStack(spacing: DesignSystem.Spacing.default.sm) {
        Text("Scheduled today")
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
        Text("Not scheduled today")
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface(dashed: true)
    }
    .padding()
    .background(DesignSystem.Colors.default.background)
}
#endif
