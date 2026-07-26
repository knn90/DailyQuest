import Core
import Foundation

/// A habit that is *not* scheduled for today, shown in the "Not scheduled today" section.
///
/// A distinct projection from `TodayHabit`, not a subset: it carries the raw `Schedule` so the view
/// can render a weekday summary the due-row type can't produce, and it has no completion state —
/// off-schedule habits aren't completable, so a completable one is unrepresentable here.
public struct OffScheduleHabit: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let schedule: Schedule
    public let cueTime: DateComponents?
    public let currentStreak: Int

    public init(
        id: UUID,
        title: String,
        schedule: Schedule,
        cueTime: DateComponents? = nil,
        currentStreak: Int
    ) {
        self.id = id
        self.title = title
        self.schedule = schedule
        self.cueTime = cueTime
        self.currentStreak = currentStreak
    }
}
