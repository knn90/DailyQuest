import Core
import Foundation

public struct ReminderRequest: Equatable, Sendable {
    public enum Trigger: Equatable, Sendable {
        case daily
        case weekly(Weekday)
        case monthly(day: Int)
        case yearly(month: Int, day: Int)
        case once(CalendarDay)
    }

    public let checklistItemId: UUID
    public let title: String
    public let body: String?
    public let trigger: Trigger
    public let hour: Int
    public let minute: Int

    public init(checklistItemId: UUID, title: String, body: String?, trigger: Trigger, hour: Int, minute: Int) {
        self.checklistItemId = checklistItemId
        self.title = title
        self.body = body
        self.trigger = trigger
        self.hour = hour
        self.minute = minute
    }
}
