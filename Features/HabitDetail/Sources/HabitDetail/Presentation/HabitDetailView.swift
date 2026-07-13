import Core
import SwiftUI

@MainActor
public struct HabitDetailView: View {
    @Environment(\.theme) private var theme
    @State private var viewModel: HabitDetailViewModel

    public init(viewModel: HabitDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.lg) {
                if let identityTag = viewModel.identityTag, !identityTag.isEmpty {
                    Text("I am the type of person who \(identityTag)")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.colors.textSecondary)
                }

                statsRow

                VStack(alignment: .leading, spacing: theme.spacing.sm) {
                    Text("Last 18 weeks")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.colors.textSecondary)
                    HeatmapView(points: viewModel.heatmapPoints)
                }
            }
            .padding(theme.spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(theme.colors.background)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.large)
        .task { await viewModel.load() }
    }

    private var statsRow: some View {
        HStack(spacing: theme.spacing.md) {
            StatTile(value: "\(viewModel.currentStreak)", label: "Current streak")
            StatTile(value: "\(viewModel.bestStreak)", label: "Best streak")
            StatTile(value: viewModel.weeklyCompletionPercent.map { "\($0)%" } ?? "—", label: "Last 7 days")
        }
    }
}

private struct StatTile: View {
    @Environment(\.theme) private var theme
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: theme.spacing.xs) {
            Text(value)
                .font(theme.fonts.title)
                .foregroundStyle(theme.colors.textPrimary)
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, theme.spacing.md)
        .background(
            RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                .fill(theme.colors.checkFill.opacity(0.4))
        )
    }
}

#if DEBUG
import Foundation

#Preview {
    NavigationStack {
        HabitDetailView(viewModel: HabitDetailViewModel(
            habitId: PreviewHabitDetailService.habitId,
            service: PreviewHabitDetailService()
        ))
    }
}

private struct PreviewHabitDetailService: HabitDetailService {
    static let habitId = UUID()

    func habit(id: UUID) async -> Habit? {
        Habit(id: Self.habitId, title: "Morning run", identityTag: "runs every morning", schedule: .daily, createdAt: Date(timeIntervalSinceNow: -120 * 86_400))
    }

    func completions(forHabitId id: UUID, from: Date, to: Date) async -> [HabitCompletion] {
        stride(from: 0, to: 120, by: 2).map {
            HabitCompletion(id: UUID(), habitId: id, date: Date(timeIntervalSinceNow: -Double($0) * 86_400))
        }
    }
}
#endif
