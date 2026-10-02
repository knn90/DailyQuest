import Foundation

public struct TodayChecklistItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let cueTime: DateComponents?
    public let isCompletedToday: Bool
    public let currentStreak: Int
    public let missedYesterday: Bool

    public init(
        id: UUID,
        title: String,
        cueTime: DateComponents? = nil,
        isCompletedToday: Bool,
        currentStreak: Int,
        missedYesterday: Bool
    ) {
        self.id = id
        self.title = title
        self.cueTime = cueTime
        self.isCompletedToday = isCompletedToday
        self.currentStreak = currentStreak
        self.missedYesterday = missedYesterday
    }
}
