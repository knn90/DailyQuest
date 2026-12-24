import Core
import Foundation
import UserNotifications

public struct UNNotificationReminderService: ReminderService {
    static let identifierNamespace = "reminder."

    private let scheduler: NotificationScheduling

    public init(scheduler: NotificationScheduling = SystemNotificationScheduler()) {
        self.scheduler = scheduler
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
        let notifications = requests.map(Self.notificationRequest(for:))
        let kept = Set(notifications.map(\.identifier))
        let stale = await scheduler.pendingRequestIdentifiers()
            .filter { $0.hasPrefix(Self.identifierNamespace) && !kept.contains($0) }
        scheduler.removePendingRequests(withIdentifiers: stale)
        for notification in notifications {
            try? await scheduler.add(notification)
        }
    }

    private static func notificationRequest(for request: ReminderRequest) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = request.title
        if let body = request.body {
            content.body = body
        }
        content.sound = .default

        let identifier = "\(identifierNamespace)\(request.checklistItemId.uuidString).\(identifierSuffix(for: request.trigger))"
        let trigger: UNCalendarNotificationTrigger
        switch request.trigger {
        case let .repeating(components):
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        case let .once(components):
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        }
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }

    private static func identifierSuffix(for trigger: ReminderRequest.Trigger) -> String {
        switch trigger {
        case let .repeating(components):
            if let weekday = components.weekday { return "wd\(weekday)" }
            if let month = components.month, let day = components.day { return "yearly.\(twoDigits(month))-\(twoDigits(day))" }
            if let day = components.day { return "monthly.\(twoDigits(day))" }
            return "daily"
        case let .once(components):
            return "once.\(components.year ?? 0)-\(twoDigits(components.month ?? 0))-\(twoDigits(components.day ?? 0))"
        }
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
