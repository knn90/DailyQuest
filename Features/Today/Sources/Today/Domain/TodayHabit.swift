import Foundation

public struct TodayHabit: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let isCompletedToday: Bool
    public let currentStreak: Int
    public let missedYesterday: Bool

    public init(
        id: UUID,
        title: String,
        isCompletedToday: Bool,
        currentStreak: Int,
        missedYesterday: Bool
    ) {
        self.id = id
        self.title = title
        self.isCompletedToday = isCompletedToday
        self.currentStreak = currentStreak
        self.missedYesterday = missedYesterday
    }
}
