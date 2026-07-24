import Core
import SwiftUI

/// GitHub-style contribution grid: 7 rows (one per weekday), weeks flowing left→right as columns.
/// Points must be in ascending date order starting on a week boundary so each column is one week.
@MainActor
struct HeatmapView: View {
    @Environment(\.theme) private var theme
    let points: [HeatmapDataPoint]

    private static let cell: CGFloat = 16
    private static let spacing: CGFloat = 3
    private let rows = Array(repeating: GridItem(.fixed(cell), spacing: spacing), count: 7)

    var body: some View {
        ViewThatFits(in: .horizontal) {
            grid
            ScrollView(.horizontal, showsIndicators: false) {
                grid
            }
            .defaultScrollAnchor(.trailing)
        }
        .frame(maxWidth: .infinity)
    }

    private var grid: some View {
        LazyHGrid(rows: rows, spacing: Self.spacing) {
            ForEach(points) { point in
                RoundedRectangle(cornerRadius: theme.radius.small, style: .continuous)
                    .fill(color(for: point))
                    .frame(width: Self.cell, height: Self.cell)
            }
        }
        .padding(.vertical, theme.spacing.xs)
    }

    private func color(for point: HeatmapDataPoint) -> Color {
        if point.intensity > 0 { return theme.colors.accent }
        return theme.colors.textSecondary.opacity(point.isScheduled ? 0.25 : 0.08)
    }
}
