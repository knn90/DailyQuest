import Foundation
import Observation

@MainActor
@Observable
public final class TodayViewModel {
    public private(set) var dueToday: [TodayHabit] = []
    public private(set) var notScheduledToday: [OffScheduleHabit] = []

    public var showsMissedYesterdayNudge: Bool {
        dueToday.contains { $0.missedYesterday }
    }

    /// Habits due today that are already marked. Counts only `dueToday` — the not-scheduled-today
    /// habits are deliberately not in play, so they belong to neither side of the day's progress.
    public var markedCount: Int {
        dueToday.count { $0.isCompletedToday }
    }

    /// Habits due today, marked or not. Zero when nothing is scheduled, where Today shows its
    /// empty state instead of a progress bar.
    public var dueCount: Int { dueToday.count }

    private let service: TodayService

    public init(service: TodayService) {
        self.service = service
    }

    public func load() async {
        let snapshot = await service.todaysSnapshot()
        dueToday = snapshot.dueToday
        notScheduledToday = snapshot.notScheduledToday
    }

    public func toggle(habitId: UUID) async {
        // Only due habits are completable. Guard before persisting so an off-schedule id (which shares
        // the screen but has no completion affordance) can never write a completion.
        guard dueToday.contains(where: { $0.id == habitId }) else { return }
        applyOptimisticToggle(habitId: habitId)
        await service.toggleCompletion(habitId: habitId)
        let snapshot = await service.todaysSnapshot()
        dueToday = snapshot.dueToday
        notScheduledToday = snapshot.notScheduledToday
    }

    private func applyOptimisticToggle(habitId: UUID) {
        guard let index = dueToday.firstIndex(where: { $0.id == habitId }) else { return }
        let current = dueToday[index]
        dueToday[index] = TodayHabit(
            id: current.id,
            title: current.title,
            cueTime: current.cueTime,
            isCompletedToday: !current.isCompletedToday,
            currentStreak: current.currentStreak,
            missedYesterday: current.missedYesterday
        )
    }
}
