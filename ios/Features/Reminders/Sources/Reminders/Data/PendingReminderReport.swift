import Foundation
import UserNotifications

/// Renders the app's pending notification requests as plain text, so `verify-dailyquest` can read
/// what is scheduled without reaching the notification center itself. Debug tooling: the app writes
/// it only behind a `dq` launch argument.
///
/// One `pending: <count>` line, then one line per request, sorted by identifier:
/// `<identifier> | <title> | repeats: <bool> | next: <ISO 8601 UTC date or none>`.
public struct PendingReminderReport: Sendable {
    private let now: @Sendable () -> Date
    private let calendar: @Sendable () -> Calendar

    public init(now: @escaping @Sendable () -> Date = Date.init, calendar: @escaping @Sendable () -> Calendar = { .current }) {
        self.now = now
        self.calendar = calendar
    }

    public func text(for requests: [UNNotificationRequest]) -> String {
        let date = now()
        let calendar = calendar()
        let lines = requests
            .sorted { $0.identifier < $1.identifier }
            .map { request in
                let repeats = request.trigger?.repeats ?? false
                let next = nextFireDate(of: request.trigger, after: date, in: calendar).map { $0.formatted(.iso8601) } ?? "none"
                return "\(request.identifier) | \(request.content.title) | repeats: \(repeats) | next: \(next)"
            }
        return (["pending: \(requests.count)"] + lines).joined(separator: "\n")
    }

    /// Calendar triggers are resolved against the injected clock and calendar, matching how the
    /// system fires them; other trigger kinds fall back to the system's own answer.
    private func nextFireDate(of trigger: UNNotificationTrigger?, after date: Date, in calendar: Calendar) -> Date? {
        switch trigger {
        case let calendarTrigger as UNCalendarNotificationTrigger:
            calendar.nextDate(after: date, matching: calendarTrigger.dateComponents, matchingPolicy: .nextTime)
        case let intervalTrigger as UNTimeIntervalNotificationTrigger:
            intervalTrigger.nextTriggerDate()
        default:
            nil
        }
    }
}
