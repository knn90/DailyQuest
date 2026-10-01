import Core
import Foundation

/// A request to schedule local reminders for a single habit. Carries everything the reminder
/// layer needs without exposing `UserNotifications` to the Domain. A reminder always has a
/// concrete fire time, so `cueTime` is required — habits without a cue produce no request.
public struct ReminderRequest: Equatable, Sendable {
    public let habitId: UUID
    public let title: String
    public let body: String?
    public let schedule: Schedule
    public let cueTime: DateComponents

    public init(
        habitId: UUID,
        title: String,
        body: String? = nil,
        schedule: Schedule,
        cueTime: DateComponents
    ) {
        self.habitId = habitId
        self.title = title
        self.body = body
        self.schedule = schedule
        self.cueTime = cueTime
    }
}
