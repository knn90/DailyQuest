import Core
import SwiftUI
import UIKit

@MainActor
public struct TodayView: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Bindable private var viewModel: TodayViewModel
    private let onAddHabit: () -> Void
    private let onArchiveHabit: (TodayHabit) -> Void
    private let onDeleteHabit: (TodayHabit) -> Void
    private let onSelectHabit: (TodayHabit) -> Void

    @State private var didEnterBackground = false

    public init(
        viewModel: TodayViewModel,
        onAddHabit: @escaping () -> Void = {},
        onArchiveHabit: @escaping (TodayHabit) -> Void = { _ in },
        onDeleteHabit: @escaping (TodayHabit) -> Void = { _ in },
        onSelectHabit: @escaping (TodayHabit) -> Void = { _ in }
    ) {
        self.viewModel = viewModel
        self.onAddHabit = onAddHabit
        self.onArchiveHabit = onArchiveHabit
        self.onDeleteHabit = onDeleteHabit
        self.onSelectHabit = onSelectHabit
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                if viewModel.showsMissedYesterdayNudge {
                    MissedYesterdayBanner()
                }

                if viewModel.dueToday.isEmpty {
                    EmptyTodayState()
                        .padding(.top, theme.spacing.lg)
                } else {
                    LazyVStack(spacing: theme.spacing.sm) {
                        ForEach(viewModel.dueToday) { habit in
                            TodayHabitRow(
                                habit: habit,
                                onToggle: { Task { await viewModel.toggle(habitId: habit.id) } },
                                onArchive: { onArchiveHabit(habit) },
                                onDelete: { onDeleteHabit(habit) },
                                onSelect: { onSelectHabit(habit) }
                            )
                        }
                    }
                }
            }
            .padding(theme.spacing.md)
        }
        .background(theme.colors.background)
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
        // The widget can complete a habit while the app is backgrounded, and `task` won't re-run for
        // a view that never disappeared — without this, returning to a foregrounded Today shows the
        // pre-toggle state.
        //
        // Gated on having actually been backgrounded: at launch `task` and the initial `.active`
        // transition would otherwise both fire, loading twice. `.inactive` alone (control centre,
        // app switcher) can't have let the widget write, so it needs no reload.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                didEnterBackground = true
            case .active where didEnterBackground:
                didEnterBackground = false
                Task { await viewModel.load() }
            default:
                break
            }
        }
    }
}

private struct TodayHabitRow: View {
    @Environment(\.theme) private var theme
    let habit: TodayHabit
    let onToggle: () -> Void
    let onArchive: () -> Void
    let onDelete: () -> Void
    let onSelect: () -> Void

    @State private var confirmingDelete = false

    var body: some View {
        HStack(spacing: theme.spacing.sm) {
            Button(action: tapped) {
                HStack(spacing: theme.spacing.md) {
                    CheckIcon(isChecked: habit.isCompletedToday)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(habit.title)
                            .font(theme.fonts.body)
                            .foregroundStyle(theme.colors.textPrimary)
                        if let subtitle = subtitle {
                            Text(subtitle)
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.colors.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(habit.isCompletedToday ? [.isButton, .isSelected] : .isButton)
            .accessibilityLabel(accessibilityLabel)

            Button(action: onSelect) {
                HStack(spacing: theme.spacing.sm) {
                    if habit.currentStreak > 0 {
                        StreakBadge(streak: habit.currentStreak)
                    }
                    Image(systemName: "chevron.right")
                        .font(theme.fonts.bodyEmphasized)
                        .foregroundStyle(theme.colors.textSecondary)
                }
                .padding(.leading, theme.spacing.xs)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(editAccessibilityLabel)
        }
        .padding(.vertical, theme.spacing.sm)
        .padding(.horizontal, theme.spacing.md)
        .background(
            RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                .fill(theme.colors.background)
                .overlay(
                    RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                        .stroke(theme.colors.textSecondary.opacity(0.2), lineWidth: 1)
                )
        )
        .contextMenu {
            Button("Archive", systemImage: "archivebox", action: onArchive)
            Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }
        }
        .confirmationDialog(
            DeleteHabitConfirmation.title,
            isPresented: $confirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(DeleteHabitConfirmation.message)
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
        return parts.joined(separator: ", ")
    }

    private var editAccessibilityLabel: String {
        var parts = ["Edit \(habit.title)"]
        if habit.currentStreak > 0 { parts.append("streak \(habit.currentStreak)") }
        return parts.joined(separator: ", ")
    }
}

private struct CheckIcon: View {
    @Environment(\.theme) private var theme
    let isChecked: Bool

    var body: some View {
        Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
            .font(.system(.title, design: .rounded))
            .foregroundStyle(isChecked ? theme.colors.textPrimary : theme.colors.textSecondary)
            .symbolEffect(.bounce, value: isChecked)
            .contentTransition(.symbolEffect(.replace))
    }
}

private struct StreakBadge: View {
    @Environment(\.theme) private var theme
    let streak: Int

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill")
            Text("\(streak)")
        }
        .font(theme.fonts.caption)
        .foregroundStyle(theme.colors.textPrimary)
        .padding(.horizontal, theme.spacing.sm)
        .padding(.vertical, theme.spacing.xs)
        .background(
            Capsule().fill(theme.colors.checkFill.opacity(0.4))
        )
    }
}

private struct MissedYesterdayBanner: View {
    @Environment(\.theme) private var theme
    var body: some View {
        HStack(spacing: theme.spacing.sm) {
            Image(systemName: "exclamationmark.bubble.fill")
                .foregroundStyle(theme.colors.textPrimary)
            Text("Get back on track — don't miss twice.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.colors.textPrimary)
            Spacer(minLength: 0)
        }
        .padding(theme.spacing.md)
        .background(
            RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                .fill(theme.colors.checkFill.opacity(0.5))
        )
    }
}

private struct EmptyTodayState: View {
    @Environment(\.theme) private var theme
    var body: some View {
        VStack(spacing: theme.spacing.sm) {
            Text("Nothing scheduled today")
                .font(theme.fonts.title)
                .foregroundStyle(theme.colors.textPrimary)
            Text("Add a habit to start a streak.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, theme.spacing.lg)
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
    private let offSchedule: [OffScheduleHabit]
    init(habits: [TodayHabit], offSchedule: [OffScheduleHabit] = []) {
        self.habits = habits
        self.offSchedule = offSchedule
    }
    func todaysSnapshot() async -> TodaySnapshot {
        TodaySnapshot(dueToday: habits, notScheduledToday: offSchedule)
    }
    func toggleCompletion(habitId: UUID) async {
        guard let i = habits.firstIndex(where: { $0.id == habitId }) else { return }
        let h = habits[i]
        habits[i] = TodayHabit(id: h.id, title: h.title, cueTime: h.cueTime, isCompletedToday: !h.isCompletedToday, currentStreak: h.currentStreak, missedYesterday: h.missedYesterday)
    }
}
#endif
