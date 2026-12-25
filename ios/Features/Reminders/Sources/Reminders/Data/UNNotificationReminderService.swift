import Core
import Foundation
import UserNotifications

public struct UNNotificationReminderService: ReminderService {
    static let identifierNamespace = "reminder."

    private let scheduler: NotificationScheduling
    private let triggerCalendar: Calendar

    public init(scheduler: NotificationScheduling = SystemNotificationScheduler(), triggerTimeZone: TimeZone = .autoupdatingCurrent) {
        self.scheduler = scheduler
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = triggerTimeZone
        triggerCalendar = calendar
    }

    public func requestAuthorization() async throws -> Bool {
        try await scheduler.requestAuthorization(options: [.alert, .sound, .badge])
    }

    public func notificationPermission() async -> NotificationPermission {
        switch await scheduler.authorizationStatus() {
        case .notDetermined:
            .notDetermined
        case .authorized, .provisional, .ephemeral:
            .allowed
        case .denied:
            .denied
        @unknown default:
            .denied
        }
    }

    public func replaceReminders(with requests: [ReminderRequest]) async {
        let notifications = requests.map(notificationRequest(for:))
        let kept = Set(notifications.map(\.identifier))
        let stale = await scheduler.pendingRequestIdentifiers()
            .filter { $0.hasPrefix(Self.identifierNamespace) && !kept.contains($0) }
        scheduler.removePendingRequests(withIdentifiers: stale)
        for notification in notifications {
            try? await scheduler.add(notification)
        }
    }

    private func notificationRequest(for request: ReminderRequest) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = request.title
        if let body = request.body {
            content.body = body
        }
        content.sound = .default

        let identifier = "\(Self.identifierNamespace)\(request.checklistItemId.uuidString).\(Self.identifierSuffix(for: request.trigger))"
        var components = request.dateComponents
        components.calendar = triggerCalendar
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: request.repeats)
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }

    private static func identifierSuffix(for trigger: ReminderRequest.Trigger) -> String {
        switch trigger {
        case .daily:
            "daily"
        case let .weekly(weekday):
            "wd\(weekday.rawValue)"
        case let .monthly(day):
            "monthly.\(twoDigits(day))"
        case let .yearly(month, day):
            "yearly.\(twoDigits(month))-\(twoDigits(day))"
        case let .once(day):
            "once.\(day.year)-\(twoDigits(day.month))-\(twoDigits(day.day))"
        }
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
