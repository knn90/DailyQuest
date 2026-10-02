import Foundation

public protocol TodayService: Sendable {
    func todaysSnapshot() async -> TodaySnapshot
    func toggleCompletion(checklistItemId: UUID) async
}
