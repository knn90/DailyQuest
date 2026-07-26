import Foundation

/// Both halves of the Today screen from a single service call, so a re-read after a toggle can't
/// leave the two lists observing different moments.
public struct TodaySnapshot: Equatable, Sendable {
    public let dueToday: [TodayHabit]
    public let notScheduledToday: [OffScheduleHabit]

    public init(dueToday: [TodayHabit], notScheduledToday: [OffScheduleHabit]) {
        self.dueToday = dueToday
        self.notScheduledToday = notScheduledToday
    }
}
