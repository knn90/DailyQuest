import Core
import SwiftUI
import UIKit

@MainActor
public struct TodayView: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Bindable private var viewModel: TodayViewModel
    private let onAddChecklistItem: () -> Void
    private let onArchiveChecklistItem: (TodayChecklistItem) -> Void
    private let onDeleteChecklistItem: (TodayChecklistItem) -> Void
    private let onSelectChecklistItem: (TodayChecklistItem) -> Void
    private let onSelectOffScheduleChecklistItem: (OffScheduleChecklistItem) -> Void

    @State private var didEnterBackground = false
    @State private var offScheduleExpanded = false

    public init(
        viewModel: TodayViewModel,
        onAddChecklistItem: @escaping () -> Void = {},
        onArchiveChecklistItem: @escaping (TodayChecklistItem) -> Void = { _ in },
        onDeleteChecklistItem: @escaping (TodayChecklistItem) -> Void = { _ in },
        onSelectChecklistItem: @escaping (TodayChecklistItem) -> Void = { _ in },
        onSelectOffScheduleChecklistItem: @escaping (OffScheduleChecklistItem) -> Void = { _ in }
    ) {
        self.viewModel = viewModel
        self.onAddChecklistItem = onAddChecklistItem
        self.onArchiveChecklistItem = onArchiveChecklistItem
        self.onDeleteChecklistItem = onDeleteChecklistItem
        self.onSelectChecklistItem = onSelectChecklistItem
        self.onSelectOffScheduleChecklistItem = onSelectOffScheduleChecklistItem
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                if viewModel.showsMissedYesterdayNudge {
                    MissedYesterdayBanner()
                }

                if viewModel.showsFullEmptyState {
                    EmptyTodayState()
                        .padding(.top, theme.spacing.lg)
                } else if viewModel.showsNothingDueLine {
                    NothingDueTodayLine()
                } else {
                    DayProgressBar(marked: viewModel.markedCount, total: viewModel.dueCount)

                    LazyVStack(spacing: theme.spacing.sm) {
                        ForEach(viewModel.dueToday) { checklistItem in
                            TodayChecklistItemRow(
                                checklistItem: checklistItem,
                                onToggle: { Task { await viewModel.toggle(checklistItemId: checklistItem.id) } },
                                onArchive: { onArchiveChecklistItem(checklistItem) },
                                onDelete: { onDeleteChecklistItem(checklistItem) },
                                onSelect: { onSelectChecklistItem(checklistItem) }
                            )
                        }
                    }
                }

                if viewModel.showsOffScheduleSection {
                    OffScheduleSection(
                        checklistItems: viewModel.notScheduledToday,
                        isExpanded: $offScheduleExpanded,
                        onSelect: onSelectOffScheduleChecklistItem
                    )
                }
            }
            .padding(theme.spacing.md)
        }
        .background(theme.colors.background)
        .navigationTitle("Today")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: onAddChecklistItem) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(TodayCopy.addTaskAccessibilityLabel)
            }
        }
        .task { await viewModel.load() }
        // Day rollover while open: the scenePhase reload below only covers a return from the
        // background, so a Today left open through midnight would keep yesterday's Due tasks.
        .task { await viewModel.reloadOnDayRollover() }
        // The view owns the live expansion; the view model can interrupt it. Seed on first
        // appearance and re-seed only when the derived value itself flips — so toggling a
        // completion (which reloads but keeps the due list non-empty) never slams the section
        // shut, while editing your last due task off today (which empties it) does expand it.
        .onChange(of: viewModel.offScheduleStartsExpanded, initial: true) { _, expanded in
            offScheduleExpanded = expanded
        }
        // The widget can complete a task while the app is backgrounded, and `task` won't re-run for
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

private struct TodayChecklistItemRow: View {
    @Environment(\.theme) private var theme
    let checklistItem: TodayChecklistItem
    let onToggle: () -> Void
    let onArchive: () -> Void
    let onDelete: () -> Void
    let onSelect: () -> Void

    @State private var confirmingDelete = false

    var body: some View {
        HStack(spacing: theme.spacing.sm) {
            Button(action: tapped) {
                HStack(spacing: theme.spacing.md) {
                    CheckIcon(isChecked: checklistItem.isCompletedToday)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(checklistItem.title)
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
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(checklistItem.isCompletedToday ? [.isButton, .isSelected] : .isButton)
            .accessibilityLabel(accessibilityLabel)

            Button(action: onSelect) {
                HStack(spacing: theme.spacing.sm) {
                    if checklistItem.currentStreak > 0 {
                        StreakBadge(streak: checklistItem.currentStreak)
                    }
                    Image(systemName: "chevron.right")
                        .font(theme.fonts.bodyEmphasized)
                        .foregroundStyle(theme.colors.textSecondary)
                }
                .padding(.leading, theme.spacing.xs)
                // The row's own padding sits outside both buttons, so this target has to reach
                // 44pt itself — with no streak badge it is otherwise just a chevron glyph.
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(editAccessibilityLabel)
        }
        .padding(.vertical, theme.spacing.sm)
        .padding(.horizontal, theme.spacing.md)
        .cardSurface()
        .contextMenu {
            Button("Archive", systemImage: "archivebox", action: onArchive)
            Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }
        }
        .confirmationDialog(
            DeleteChecklistItemConfirmation.title,
            isPresented: $confirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(DeleteChecklistItemConfirmation.message)
        }
    }

    private func tapped() {
        if !checklistItem.isCompletedToday {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        onToggle()
    }

    private var subtitle: String? {
        formattedCueTime(checklistItem.cueTime)
    }

    private var accessibilityLabel: String {
        var parts = [checklistItem.title]
        if let subtitle { parts.append("at \(subtitle)") }
        parts.append(checklistItem.isCompletedToday ? "completed" : "not completed")
        return parts.joined(separator: ", ")
    }

    private var editAccessibilityLabel: String {
        var parts = ["Edit \(checklistItem.title)"]
        if checklistItem.currentStreak > 0 { parts.append("streak \(checklistItem.currentStreak)") }
        return parts.joined(separator: ", ")
    }
}

/// Formats a task's cue time for a row subtitle (e.g. `6:30 AM`), or nil when the task is untimed.
private func formattedCueTime(_ cue: DateComponents?) -> String? {
    guard let cue, let hour = cue.hour else { return nil }
    var components = DateComponents()
    components.hour = hour
    components.minute = cue.minute ?? 0
    guard let date = Calendar.current.date(from: components) else { return nil }
    return date.formatted(date: .omitted, time: .shortened)
}

private struct OffScheduleSection: View {
    @Environment(\.theme) private var theme
    let checklistItems: [OffScheduleChecklistItem]
    @Binding var isExpanded: Bool
    let onSelect: (OffScheduleChecklistItem) -> Void

    var body: some View {
        VStack(spacing: theme.spacing.sm) {
            Button {
                withAnimation { isExpanded.toggle() }
            } label: {
                HStack(spacing: theme.spacing.sm) {
                    Text("Not scheduled today")
                        .font(theme.fonts.bodyEmphasized)
                        .foregroundStyle(theme.colors.textPrimary)
                    Text("\(checklistItems.count)")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.colors.textSecondary)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(theme.fonts.bodyEmphasized)
                        .foregroundStyle(theme.colors.textSecondary)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(TodayCopy.notScheduledAccessibilityLabel(count: checklistItems.count))
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint(isExpanded ? "Collapse" : "Expand")

            if isExpanded {
                LazyVStack(spacing: theme.spacing.sm) {
                    ForEach(checklistItems) { checklistItem in
                        OffScheduleChecklistItemRow(checklistItem: checklistItem, onSelect: { onSelect(checklistItem) })
                    }
                }
            }
        }
    }
}

private struct OffScheduleChecklistItemRow: View {
    @Environment(\.theme) private var theme
    let checklistItem: OffScheduleChecklistItem
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: theme.spacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(checklistItem.title)
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.colors.textSecondary)
                    Text(subtitle)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.colors.textSecondary)
                }
                Spacer(minLength: 0)
                if checklistItem.currentStreak > 0 {
                    StreakBadge(streak: checklistItem.currentStreak, muted: true)
                }
                Image(systemName: "chevron.right")
                    .font(theme.fonts.bodyEmphasized)
                    .foregroundStyle(theme.colors.textSecondary)
            }
            .padding(.vertical, theme.spacing.sm)
            .padding(.horizontal, theme.spacing.md)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .cardSurface(dashed: true)
        .accessibilityLabel(accessibilityLabel)
    }

    private var subtitle: String {
        let summary = WeekdaySummaryFormatter.string(for: checklistItem.schedule)
        guard let cue = formattedCueTime(checklistItem.cueTime) else { return summary }
        return "\(summary) · \(cue)"
    }

    private var accessibilityLabel: String {
        var parts = ["Edit \(checklistItem.title)", subtitle]
        if checklistItem.currentStreak > 0 { parts.append("streak \(checklistItem.currentStreak)") }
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
    // Muted (grey) for off-schedule rows, where nothing is at stake today; green otherwise.
    var muted: Bool = false

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill")
            Text("\(streak)")
        }
        .font(theme.fonts.caption)
        .foregroundStyle(muted ? theme.colors.textSecondary : theme.colors.textPrimary)
        .padding(.horizontal, theme.spacing.sm)
        .padding(.vertical, theme.spacing.xs)
        .background(
            Capsule().fill(
                muted
                    ? theme.colors.textSecondary.opacity(0.15)
                    : theme.colors.checkFill.opacity(theme.opacities.tonalFill)
            )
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
            Text(TodayCopy.emptyStateTitle)
                .font(theme.fonts.title)
                .foregroundStyle(theme.colors.textPrimary)
            Text(TodayCopy.emptyStateMessage)
                .font(theme.fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, theme.spacing.lg)
    }
}

/// Small inline line for the nothing-due-but-tasks-exist state — no large title, no call to
/// action, so it never reads like the full empty state.
private struct NothingDueTodayLine: View {
    @Environment(\.theme) private var theme
    var body: some View {
        Text("Nothing due today — enjoy the rest day.")
            .font(theme.fonts.body)
            .foregroundStyle(theme.colors.textSecondary)
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview(TodayCopy.previewWithTasks) {
    NavigationStack {
        TodayView(viewModel: previewViewModel(PreviewTodayService(checklistItems: [
            TodayChecklistItem(id: UUID(), title: "Morning run", cueTime: DateComponents(hour: 7, minute: 0), isCompletedToday: true, currentStreak: 5, missedYesterday: false),
            TodayChecklistItem(id: UUID(), title: "Read", cueTime: DateComponents(hour: 21, minute: 30), isCompletedToday: false, currentStreak: 2, missedYesterday: true),
            TodayChecklistItem(id: UUID(), title: "Stretch", cueTime: nil, isCompletedToday: false, currentStreak: 0, missedYesterday: false)
        ], offSchedule: [
            OffScheduleChecklistItem(id: UUID(), title: "Gym", schedule: .weekdays([.monday, .thursday], from: CalendarDay(Date())), cueTime: DateComponents(hour: 6, minute: 30), currentStreak: 3),
            OffScheduleChecklistItem(id: UUID(), title: "Meal prep", schedule: .weekdays([.saturday], from: CalendarDay(Date())), cueTime: nil, currentStreak: 0)
        ])))
    }
}

#Preview("Nothing due, off-schedule exist") {
    NavigationStack {
        TodayView(viewModel: previewViewModel(PreviewTodayService(checklistItems: [], offSchedule: [
            OffScheduleChecklistItem(id: UUID(), title: "Gym", schedule: .weekdays([.monday, .thursday], from: CalendarDay(Date())), cueTime: DateComponents(hour: 6, minute: 30), currentStreak: 3),
            OffScheduleChecklistItem(id: UUID(), title: "Meal prep", schedule: .weekdays([.saturday], from: CalendarDay(Date())), cueTime: nil, currentStreak: 0)
        ])))
    }
}

#Preview(TodayCopy.previewNoTasks) {
    NavigationStack {
        TodayView(viewModel: previewViewModel(PreviewTodayService(checklistItems: [])))
    }
}

@MainActor
private func previewViewModel(_ service: PreviewTodayService) -> TodayViewModel {
    TodayViewModel(service: service, dayChanges: { AsyncStream { $0.finish() } })
}

@MainActor
private final class PreviewTodayService: TodayService {
    private var checklistItems: [TodayChecklistItem]
    private let offSchedule: [OffScheduleChecklistItem]
    init(checklistItems: [TodayChecklistItem], offSchedule: [OffScheduleChecklistItem] = []) {
        self.checklistItems = checklistItems
        self.offSchedule = offSchedule
    }
    func todaysSnapshot() async -> TodaySnapshot {
        TodaySnapshot(dueToday: checklistItems, notScheduledToday: offSchedule)
    }
    func toggleCompletion(checklistItemId: UUID) async {
        guard let i = checklistItems.firstIndex(where: { $0.id == checklistItemId }) else { return }
        let h = checklistItems[i]
        checklistItems[i] = TodayChecklistItem(id: h.id, title: h.title, cueTime: h.cueTime, isCompletedToday: !h.isCompletedToday, currentStreak: h.currentStreak, missedYesterday: h.missedYesterday)
    }
}
#endif
