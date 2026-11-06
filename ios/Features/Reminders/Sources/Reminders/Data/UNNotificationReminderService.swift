import Core
import Foundation
import UserNotifications

/// `ReminderService` backed by the system notification center. Translates a `ReminderRequest`'s
/// schedule into repeating `UNCalendarNotificationTrigger`s — one for every day, one per selected
/// weekday for every 1 week — keyed by a stable, task-scoped identifier so they can be cancelled
/// later. Other Schedules get no Reminder yet.
public struct UNNotificationReminderService: ReminderService {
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
        // Provisional and ephemeral authorization still deliver Reminders.
        case .authorized, .provisional, .ephemeral:
            .allowed
        case .denied:
            .denied
        @unknown default:
            .denied
        }
    }

    public func schedule(_ request: ReminderRequest) async throws {
        // Idempotent: drop this task's existing reminders before re-adding so repeated
        // create/update calls never leave duplicates.
        await cancel(checklistItemId: request.checklistItemId)
        // A weekday-every-day task produces 7 triggers; with the iOS 64 pending-notification cap
        // that bounds us to ~9 such tasks. Revisit if tasks gain multiple cues (see #38).
        for notification in Self.notificationRequests(for: request) {
            try await scheduler.add(notification)
        }
    }

    public func cancel(checklistItemId: UUID) async {
        let prefix = Self.identifierPrefix(for: checklistItemId)
        let identifiers = await scheduler.pendingRequestIdentifiers().filter { $0.hasPrefix(prefix) }
        scheduler.removePendingRequests(withIdentifiers: identifiers)
    }

    public func pendingCount() async -> Int {
        // Count only reminders this service scheduled, not unrelated app notifications.
        await scheduler.pendingRequestIdentifiers().filter { $0.hasPrefix(Self.identifierNamespace) }.count
    }
}

extension UNNotificationReminderService {
    /// Prefix shared by every reminder identifier this service creates, so its requests can be
    /// told apart from any other notifications in the center.
    static let identifierNamespace = "reminder."

    static func identifierPrefix(for checklistItemId: UUID) -> String {
        "\(identifierNamespace)\(checklistItemId.uuidString)."
    }

    static func notificationRequests(for request: ReminderRequest) -> [UNNotificationRequest] {
        let content = UNMutableNotificationContent()
        content.title = request.title
        if let body = request.body {
            content.body = body
        }
        content.sound = .default

        let prefix = identifierPrefix(for: request.checklistItemId)

        switch (request.schedule.interval, request.schedule.unit) {
        case (1, .day):
            let trigger = makeTrigger(weekday: nil, cueTime: request.cueTime)
            return [UNNotificationRequest(identifier: "\(prefix)daily", content: content, trigger: trigger)]
        case (1, .week(let days)):
            return days
                .sorted { $0.rawValue < $1.rawValue }
                .map { day in
                    let trigger = makeTrigger(weekday: day.rawValue, cueTime: request.cueTime)
                    return UNNotificationRequest(identifier: "\(prefix)wd\(day.rawValue)", content: content, trigger: trigger)
                }
        default:
            return []
        }
    }

    /// Builds a repeating calendar trigger from the cue hour/minute, optionally constrained to a
    /// `Calendar.weekday` (1 = Sunday … 7 = Saturday, matching `Weekday.rawValue`).
    private static func makeTrigger(weekday: Int?, cueTime: DateComponents) -> UNCalendarNotificationTrigger {
        var components = DateComponents()
        components.hour = cueTime.hour
        components.minute = cueTime.minute
        components.weekday = weekday
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
    }
}
