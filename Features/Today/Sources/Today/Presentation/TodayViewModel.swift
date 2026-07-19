import Core
import Foundation
import Observation

@MainActor
@Observable
public final class TodayViewModel {
    public private(set) var habits: [TodayHabit] = []

    public var showsMissedYesterdayNudge: Bool {
        habits.contains { $0.missedYesterday }
    }

    private let service: TodayService

    public init(service: TodayService) {
        self.service = service
    }

    public func load() async {
        habits = await service.todaysHabits()
    }

    public func toggle(habitId: UUID) async {
        await PerfLog.measureAsync("VM.toggle TOTAL") {
            PerfLog.measure("VM.applyOptimisticToggle") { applyOptimisticToggle(habitId: habitId) }
            await PerfLog.measureAsync("VM.service.toggleCompletion") {
                await service.toggleCompletion(habitId: habitId)
            }
            habits = await PerfLog.measureAsync("VM.refetch todaysHabits") { await service.todaysHabits() }
        }
    }

    private func applyOptimisticToggle(habitId: UUID) {
        guard let index = habits.firstIndex(where: { $0.id == habitId }) else { return }
        let current = habits[index]
        habits[index] = TodayHabit(
            id: current.id,
            title: current.title,
            cueTime: current.cueTime,
            isCompletedToday: !current.isCompletedToday,
            currentStreak: current.currentStreak,
            missedYesterday: current.missedYesterday
        )
    }
}
