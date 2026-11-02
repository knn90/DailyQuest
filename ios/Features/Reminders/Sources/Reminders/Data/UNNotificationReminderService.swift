import Core
import Foundation
import UserNotifications

/// `ReminderService` backed by the system notification center. Translates a `ReminderRequest`'s
/// schedule into `UNCalendarNotificationTrigger`s, keyed by a stable, task-scoped identifier so they
/// can be cancelled later: one repeating trigger for `.daily`, one per selected weekday for
/// `.weekdays`, and one-shot triggers for the next occurrences of `.interval`, which a repeating
/// trigger can't express. `ReminderSync` tops those up on launch.
public struct UNNotificationReminderService: ReminderService {
    private let scheduler: NotificationScheduling
    private let now: @Sendable () -> Date
    private let calendar: @Sendable () -> Calendar

    public init(
        scheduler: NotificationScheduling = SystemNotificationScheduler(),
        now: @escaping @Sendable () -> Date = Date.init,
        calendar: @escaping @Sendable () -> Calendar = { .current }
    ) {
        self.scheduler = scheduler
        self.now = now
        self.calendar = calendar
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
        for notification in Self.notificationRequests(for: request, now: now(), calendar: calendar()) {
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
    static let intervalOccurrenceLimit = 4

    static func identifierPrefix(for checklistItemId: UUID) -> String {
        "\(identifierNamespace)\(checklistItemId.uuidString)."
    }

    static func notificationRequests(
        for request: ReminderRequest,
        now: Date,
        calendar: Calendar
    ) -> [UNNotificationRequest] {
        let content = UNMutableNotificationContent()
        content.title = request.title
        if let body = request.body {
            content.body = body
        }
        content.sound = .default

        let prefix = identifierPrefix(for: request.checklistItemId)

        switch request.schedule {
        case .daily:
            let trigger = makeTrigger(weekday: nil, cueTime: request.cueTime)
            return [UNNotificationRequest(identifier: "\(prefix)daily", content: content, trigger: trigger)]
        case .weekdays(let days):
            return days
                .sorted { $0.rawValue < $1.rawValue }
                .map { day in
                    let trigger = makeTrigger(weekday: day.rawValue, cueTime: request.cueTime)
                    return UNNotificationRequest(identifier: "\(prefix)wd\(day.rawValue)", content: content, trigger: trigger)
                }
        case .interval(let interval):
            return upcomingFireComponents(of: interval, cueTime: request.cueTime, now: now, calendar: calendar)
                .map { components in
                    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                    let identifier = "\(prefix)on\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
                    return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
                }
        }
    }

    /// Asks for one extra occurrence because today's may already be past its Cue time.
    private static func upcomingFireComponents(
        of interval: ScheduleInterval,
        cueTime: DateComponents,
        now: Date,
        calendar: Calendar
    ) -> [DateComponents] {
        let fireComponents = interval
            .occurrences(onOrAfter: now, limit: intervalOccurrenceLimit + 1, calendar: calendar)
            .compactMap { day -> DateComponents? in
                var components = calendar.dateComponents([.year, .month, .day], from: day)
                components.hour = cueTime.hour
                components.minute = cueTime.minute
                guard let fireDate = calendar.date(from: components), fireDate > now else { return nil }
                return components
            }
        return Array(fireComponents.prefix(intervalOccurrenceLimit))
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
