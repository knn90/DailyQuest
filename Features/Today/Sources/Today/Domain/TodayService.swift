import Foundation

public protocol TodayService: Sendable {
    func todaysSnapshot() async -> TodaySnapshot
    func toggleCompletion(habitId: UUID) async
}
