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
            VStack(alignment: .leading, spacing: DQSpacing.large) {
                if let identityTag = viewModel.identityTag, !identityTag.isEmpty {
                    Text("I am the type of person who \(identityTag)")
                        .font(.dqBody)
                        .foregroundStyle(Color.dqAccent)
                }

                statsRow

                VStack(alignment: .leading, spacing: DQSpacing.small) {
                    Text("Last 18 weeks")
                        .font(.dqCaption)
                        .foregroundStyle(Color.dqAccent)
                    HeatmapView(points: viewModel.heatmapPoints)
                }
            }
            .padding(DQSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.dqBackground)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.large)
        .task { await viewModel.load() }
    }

    private var statsRow: some View {
        HStack(spacing: DQSpacing.medium) {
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
        VStack(spacing: DQSpacing.xSmall) {
            Text(value)
                .font(.dqTitle)
                .foregroundStyle(Color.dqPrimary)
            Text(label)
                .font(.dqCaption)
                .foregroundStyle(Color.dqAccent)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DQSpacing.medium)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.dqCheckFill.opacity(0.4))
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
