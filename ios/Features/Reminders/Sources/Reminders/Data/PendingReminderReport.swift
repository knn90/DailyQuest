#if DEBUG
import Foundation
import UserNotifications

struct PendingReminderReport {
    func text(for requests: [UNNotificationRequest]) -> String {
        let format = Date.ISO8601FormatStyle(timeZone: .autoupdatingCurrent)
        let lines = requests
            .sorted { $0.identifier < $1.identifier }
            .map { request in
                let repeats = request.trigger?.repeats ?? false
                let next = nextFireDate(of: request.trigger).map { $0.formatted(format) } ?? "none"
                return "\(request.identifier) | \(request.content.title) | repeats: \(repeats) | next: \(next)"
            }
        return (["pending: \(requests.count)"] + lines).joined(separator: "\n")
    }

    private func nextFireDate(of trigger: UNNotificationTrigger?) -> Date? {
        switch trigger {
        case let calendarTrigger as UNCalendarNotificationTrigger:
            calendarTrigger.nextTriggerDate()
        case let intervalTrigger as UNTimeIntervalNotificationTrigger:
            intervalTrigger.nextTriggerDate()
        default:
            nil
        }
    }
}
#endif
