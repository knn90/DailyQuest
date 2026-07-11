import Core
import SwiftUI

@MainActor
public struct HabitDetailView: View {
    @State private var viewModel: HabitDetailViewModel

    public init(viewModel: HabitDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                if let identityTag = viewModel.identityTag, !identityTag.isEmpty {
                    Text("I am the type of person who \(identityTag)")
                        .font(DesignSystem.Font.body)
                        .foregroundStyle(DesignSystem.Color.textSecondary)
                }

                statsRow

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    Text("Last 18 weeks")
                        .font(DesignSystem.Font.caption)
                        .foregroundStyle(DesignSystem.Color.textSecondary)
                    HeatmapView(points: viewModel.heatmapPoints)
                }
            }
            .padding(DesignSystem.Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(DesignSystem.Color.background)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.large)
        .task { await viewModel.load() }
    }

    private var statsRow: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            StatTile(value: "\(viewModel.currentStreak)", label: "Current streak")
            StatTile(value: "\(viewModel.bestStreak)", label: "Best streak")
            StatTile(value: viewModel.weeklyCompletionPercent.map { "\($0)%" } ?? "—", label: "Last 7 days")
        }
    }
}

private struct StatTile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.xs) {
            Text(value)
                .font(DesignSystem.Font.title)
                .foregroundStyle(DesignSystem.Color.textPrimary)
            Text(label)
                .font(DesignSystem.Font.caption)
                .foregroundStyle(DesignSystem.Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.card, style: .continuous)
                .fill(DesignSystem.Color.checkFill.opacity(0.4))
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
