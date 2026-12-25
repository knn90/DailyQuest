import Core
import Foundation

public struct ReminderScheduler: Sendable {
    private let service: ReminderService
    private let now: @Sendable () -> Date
    private let calendar: @Sendable () -> Calendar

    public init(
        service: ReminderService,
        now: @escaping @Sendable () -> Date = Date.init,
        calendar: @escaping @Sendable () -> Calendar = { .current }
    ) {
        self.service = service
        self.now = now
        self.calendar = calendar
    }

    public func rescheduleAll(for checklistItems: [ChecklistItem]) async {
        let plan = ReminderPlan(now: now(), timeZone: calendar().timeZone)
        await service.replaceReminders(with: plan.requests(for: checklistItems))
    }

    public func requestAuthorization() async -> Bool {
        (try? await service.requestAuthorization()) ?? false
    }

    public func notificationPermission() async -> NotificationPermission {
        await service.notificationPermission()
    }
}
