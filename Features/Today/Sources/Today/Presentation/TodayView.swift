import Core
import SwiftUI
import UIKit

@MainActor
public struct TodayView: View {
    @Bindable private var viewModel: TodayViewModel
    private let onAddHabit: () -> Void
    private let onEditHabit: (TodayHabit) -> Void
    private let onArchiveHabit: (TodayHabit) -> Void
    private let onDeleteHabit: (TodayHabit) -> Void
    private let onSelectHabit: (TodayHabit) -> Void

    public init(
        viewModel: TodayViewModel,
        onAddHabit: @escaping () -> Void = {},
        onEditHabit: @escaping (TodayHabit) -> Void = { _ in },
        onArchiveHabit: @escaping (TodayHabit) -> Void = { _ in },
        onDeleteHabit: @escaping (TodayHabit) -> Void = { _ in },
        onSelectHabit: @escaping (TodayHabit) -> Void = { _ in }
    ) {
        self.viewModel = viewModel
        self.onAddHabit = onAddHabit
        self.onEditHabit = onEditHabit
        self.onArchiveHabit = onArchiveHabit
        self.onDeleteHabit = onDeleteHabit
        self.onSelectHabit = onSelectHabit
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: DQSpacing.medium) {
                if viewModel.showsMissedYesterdayNudge {
                    MissedYesterdayBanner()
                }

                if viewModel.habits.isEmpty {
                    EmptyTodayState()
                        .padding(.top, DQSpacing.large)
                } else {
                    LazyVStack(spacing: DQSpacing.small) {
                        ForEach(viewModel.habits) { habit in
                            TodayHabitRow(
                                habit: habit,
                                onToggle: { Task { await viewModel.toggle(habitId: habit.id) } },
                                onEdit: { onEditHabit(habit) },
                                onArchive: { onArchiveHabit(habit) },
                                onDelete: { onDeleteHabit(habit) },
                                onSelect: { onSelectHabit(habit) }
                            )
                        }
                    }
                }
            }
            .padding(DQSpacing.medium)
        }
        .background(Color.dqBackground)
        .navigationTitle("Today")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: onAddHabit) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add habit")
            }
        }
        .task { await viewModel.load() }
    }
}

private struct TodayHabitRow: View {
    let habit: TodayHabit
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onArchive: () -> Void
    let onDelete: () -> Void
    let onSelect: () -> Void

    @State private var confirmingDelete = false

    var body: some View {
        HStack(spacing: DQSpacing.small) {
            Button(action: tapped) {
                HStack(spacing: DQSpacing.medium) {
                    CheckIcon(isChecked: habit.isCompletedToday)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(habit.title)
                            .font(.dqBody)
                            .foregroundStyle(Color.dqPrimary)
                        if let subtitle = subtitle {
                            Text(subtitle)
                                .font(.dqCaption)
                                .foregroundStyle(Color.dqAccent)
                        }
                    }
                    Spacer(minLength: 0)
                    if habit.currentStreak > 0 {
                        StreakBadge(streak: habit.currentStreak)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(habit.isCompletedToday ? [.isButton, .isSelected] : .isButton)
            .accessibilityLabel(accessibilityLabel)

            Button(action: onSelect) {
                Image(systemName: "chevron.right")
                    .font(.dqBody.weight(.semibold))
                    .foregroundStyle(Color.dqAccent)
                    .padding(.leading, DQSpacing.xSmall)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("View \(habit.title) details")
        }
        .padding(.vertical, DQSpacing.small)
        .padding(.horizontal, DQSpacing.medium)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.dqBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.dqAccent.opacity(0.2), lineWidth: 1)
                )
        )
        .contextMenu {
            Button("Edit", systemImage: "pencil", action: onEdit)
            Button("Archive", systemImage: "archivebox", action: onArchive)
            Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }
        }
        .confirmationDialog(
            "Delete this habit?",
            isPresented: $confirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes the habit and its history. This can't be undone.")
        }
    }

    private func tapped() {
        if !habit.isCompletedToday {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        onToggle()
    }

    private var subtitle: String? {
        guard let cue = habit.cueTime, let hour = cue.hour else { return nil }
        var components = DateComponents()
        components.hour = hour
        components.minute = cue.minute ?? 0
        guard let date = Calendar.current.date(from: components) else { return nil }
        return date.formatted(date: .omitted, time: .shortened)
    }

    private var accessibilityLabel: String {
        var parts = [habit.title]
        if let subtitle { parts.append("at \(subtitle)") }
        parts.append(habit.isCompletedToday ? "completed" : "not completed")
        if habit.currentStreak > 0 { parts.append("streak \(habit.currentStreak)") }
        return parts.joined(separator: ", ")
    }
}

private struct CheckIcon: View {
    let isChecked: Bool

    var body: some View {
        Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 28, weight: .regular))
            .foregroundStyle(isChecked ? Color.dqPrimary : Color.dqAccent)
            .symbolEffect(.bounce, value: isChecked)
            .contentTransition(.symbolEffect(.replace))
    }
}

private struct StreakBadge: View {
    let streak: Int

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill")
            Text("\(streak)")
        }
        .font(.dqCaption)
        .foregroundStyle(Color.dqPrimary)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(Color.dqCheckFill.opacity(0.4))
        )
    }
}

private struct MissedYesterdayBanner: View {
    var body: some View {
        HStack(spacing: DQSpacing.small) {
            Image(systemName: "exclamationmark.bubble.fill")
                .foregroundStyle(Color.dqPrimary)
            Text("Get back on track — don't miss twice.")
                .font(.dqBody)
                .foregroundStyle(Color.dqPrimary)
            Spacer(minLength: 0)
        }
        .padding(DQSpacing.medium)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.dqCheckFill.opacity(0.5))
        )
    }
}

private struct EmptyTodayState: View {
    var body: some View {
        VStack(spacing: DQSpacing.small) {
            Text("Nothing scheduled today")
                .font(.dqTitle)
                .foregroundStyle(Color.dqPrimary)
            Text("Add a habit to start a streak.")
                .font(.dqBody)
                .foregroundStyle(Color.dqAccent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DQSpacing.large)
    }
}

#if DEBUG
#Preview("With habits") {
    NavigationStack {
        TodayView(viewModel: TodayViewModel(service: PreviewTodayService(habits: [
            TodayHabit(id: UUID(), title: "Morning run", cueTime: DateComponents(hour: 7, minute: 0), isCompletedToday: true, currentStreak: 5, missedYesterday: false),
            TodayHabit(id: UUID(), title: "Read", cueTime: DateComponents(hour: 21, minute: 30), isCompletedToday: false, currentStreak: 2, missedYesterday: true),
            TodayHabit(id: UUID(), title: "Stretch", cueTime: nil, isCompletedToday: false, currentStreak: 0, missedYesterday: false)
        ])))
    }
}

@MainActor
private final class PreviewTodayService: TodayService {
    private var habits: [TodayHabit]
    init(habits: [TodayHabit]) { self.habits = habits }
    func todaysHabits() async -> [TodayHabit] { habits }
    func toggleCompletion(habitId: UUID) async {
        guard let i = habits.firstIndex(where: { $0.id == habitId }) else { return }
        let h = habits[i]
        habits[i] = TodayHabit(id: h.id, title: h.title, cueTime: h.cueTime, isCompletedToday: !h.isCompletedToday, currentStreak: h.currentStreak, missedYesterday: h.missedYesterday)
    }
}
#endif
