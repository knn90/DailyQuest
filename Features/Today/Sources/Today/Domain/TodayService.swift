import Foundation

public protocol TodayService: Sendable {
    func todaysHabits() async -> [TodayHabit]
    func toggleCompletion(habitId: UUID) async
}
