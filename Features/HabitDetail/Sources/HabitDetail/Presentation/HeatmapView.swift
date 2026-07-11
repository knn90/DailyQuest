import Core
import SwiftUI

/// GitHub-style contribution grid: 7 rows (one per weekday), weeks flowing left→right as columns.
/// Points must be in ascending date order starting on a week boundary so each column is one week.
@MainActor
struct HeatmapView: View {
    let points: [HeatmapDataPoint]

    private static let cell: CGFloat = 13
    private static let spacing: CGFloat = 3
    private let rows = Array(repeating: GridItem(.fixed(cell), spacing: spacing), count: 7)

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHGrid(rows: rows, spacing: Self.spacing) {
                ForEach(points) { point in
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.small, style: .continuous)
                        .fill(color(for: point))
                        .frame(width: Self.cell, height: Self.cell)
                }
            }
            .padding(.vertical, DesignSystem.Spacing.xs)
        }
        .defaultScrollAnchor(.trailing)
    }

    private func color(for point: HeatmapDataPoint) -> Color {
        if point.intensity > 0 { return DesignSystem.Color.accent }
        return DesignSystem.Color.textSecondary.opacity(point.isScheduled ? 0.25 : 0.08)
    }
}
