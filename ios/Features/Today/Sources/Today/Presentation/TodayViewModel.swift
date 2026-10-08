import Foundation
import Observation

@MainActor
@Observable
public final class TodayViewModel {
    public private(set) var dueToday: [TodayChecklistItem] = []
    public private(set) var notScheduledToday: [OffScheduleChecklistItem] = []

    public var showsMissedYesterdayNudge: Bool {
        dueToday.contains { $0.missedYesterday }
    }

    /// The large empty state, reserved for the genuinely-zero-tasks case so it never says the
    /// same thing as the "nothing due today" line.
    public var showsFullEmptyState: Bool {
        dueToday.isEmpty && notScheduledToday.isEmpty
    }

    /// The small inline "nothing due today" line: nothing is due, but off-schedule tasks exist
    /// below — so the screen isn't actually empty.
    public var showsNothingDueLine: Bool {
        dueToday.isEmpty && !notScheduledToday.isEmpty
    }

    /// Whether the off-schedule section renders at all. There is no empty-but-present state, so its
    /// header never appears over zero content.
    public var showsOffScheduleSection: Bool {
        !notScheduledToday.isEmpty
    }

    /// Derived seed for the disclosure: expanded when the due list is empty (so the tasks below
    /// aren't stranded under a closed section), collapsed otherwise. The view owns the live state
    /// and re-seeds from this only when it flips.
    public var offScheduleStartsExpanded: Bool {
        dueToday.isEmpty
    }

    /// Tasks due today that are already marked. Counts only `dueToday` — the not-scheduled-today
    /// tasks are deliberately not in play, so they belong to neither side of the day's progress.
    public var markedCount: Int {
        dueToday.count { $0.isCompletedToday }
    }

    /// Tasks due today, marked or not. Zero when nothing is scheduled, where Today shows its
    /// empty state instead of a progress bar.
    public var dueCount: Int { dueToday.count }

    private let service: TodayService
    private let dayChanges: @Sendable () -> AsyncStream<Void>

    /// `dayChanges` makes a fresh stream that emits each time the calendar day changes; it is a
    /// factory so the view can start listening again each time it reappears.
    public init(
        service: TodayService,
        dayChanges: @escaping @Sendable () -> AsyncStream<Void> = TodayViewModel.systemDayChanges
    ) {
        self.service = service
        self.dayChanges = dayChanges
    }

    public func load() async {
        let snapshot = await service.todaysSnapshot()
        dueToday = snapshot.dueToday
        notScheduledToday = snapshot.notScheduledToday
    }

    /// Day rollover while Today stays open: reloads on each day change until the stream ends or
    /// the calling task is cancelled.
    public func reloadOnDayRollover() async {
        for await _ in dayChanges() {
            await load()
        }
    }

    /// The system's day-change notification, which fires at midnight and when the clock or time
    /// zone moves the date while the app is running.
    public static let systemDayChanges: @Sendable () -> AsyncStream<Void> = {
        AsyncStream { continuation in
            let listening = Task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    continuation.yield()
                }
            }
            continuation.onTermination = { _ in listening.cancel() }
        }
    }

    public func toggle(checklistItemId: UUID) async {
        // Only due tasks are completable. Guard before persisting so an off-schedule id (which shares
        // the screen but has no completion affordance) can never write a completion.
        guard dueToday.contains(where: { $0.id == checklistItemId }) else { return }
        applyOptimisticToggle(checklistItemId: checklistItemId)
        await service.toggleCompletion(checklistItemId: checklistItemId)
        let snapshot = await service.todaysSnapshot()
        dueToday = snapshot.dueToday
        notScheduledToday = snapshot.notScheduledToday
    }

    private func applyOptimisticToggle(checklistItemId: UUID) {
        guard let index = dueToday.firstIndex(where: { $0.id == checklistItemId }) else { return }
        let current = dueToday[index]
        dueToday[index] = TodayChecklistItem(
            id: current.id,
            title: current.title,
            cueTime: current.cueTime,
            isCompletedToday: !current.isCompletedToday,
            currentStreak: current.currentStreak,
            missedYesterday: current.missedYesterday
        )
    }
}
