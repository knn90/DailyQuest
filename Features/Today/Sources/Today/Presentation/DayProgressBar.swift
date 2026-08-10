import Core
import SwiftUI

/// The day's progress as one segment per habit due today.
///
/// Segments are deliberate rather than a continuous fill: with a handful of habits, marking one
/// visibly claims a whole pill, which a 1/N sliver would not. The trade-off is that segments get
/// narrow as the list grows — the metaphor is per-habit, so it tracks the habit count by design.
struct DayProgressBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let marked: Int
    let total: Int

    /// Tracks Dynamic Type so the bar keeps its weight against the label beside it.
    @ScaledMetric(relativeTo: .caption) private var height: CGFloat = 8

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            Text(label)
                .font(theme.fonts.bodyEmphasized)
                .foregroundStyle(theme.colors.textPrimary)
            HStack(spacing: theme.spacing.xs) {
                ForEach(0..<total, id: \.self) { index in
                    Capsule()
                        .fill(
                            index < marked
                                ? theme.colors.checkFill
                                : theme.colors.textSecondary.opacity(theme.opacities.hairlineDashed)
                        )
                        .frame(height: height)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: marked)
        }
        .padding(theme.spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        // One element: VoiceOver reads the summary, not the label plus N anonymous shapes.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Today's progress")
        .accessibilityValue(label)
    }

    private var label: String {
        marked == total ? "All \(total) marked" : "\(marked) of \(total) marked"
    }
}

#if DEBUG
#Preview("Counts") {
    @Previewable @State var marked = 1
    return VStack(spacing: DesignSystem.Spacing.default.md) {
        DayProgressBar(marked: marked, total: 2)
        DayProgressBar(marked: marked, total: 8)
        DayProgressBar(marked: marked, total: 20)
        DayProgressBar(marked: 3, total: 3)
        Stepper("Marked: \(marked)", value: $marked, in: 0...20)
    }
    .padding()
    .background(DesignSystem.Colors.default.background)
}
#endif
