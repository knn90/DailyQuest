import Core
import Foundation

/// Translates task lifecycle into `ReminderService` calls. Scheduling is best-effort — failures
/// are swallowed so a task edit is never blocked by the notification center.
public struct ReminderScheduler: Sendable {
    private let service: ReminderService

    public init(service: ReminderService) {
        self.service = service
    }

    /// (Re)schedules the task's reminders, or cancels them if the task has no cue time (e.g. the
    /// cue was cleared on edit).
    public func schedule(for checklistItem: ChecklistItem) async {
        guard let request = ReminderRequest(checklistItem: checklistItem) else {
            await service.cancel(checklistItemId: checklistItem.id)
            return
        }
        try? await service.schedule(request)
    }

    public func cancel(checklistItemId: UUID) async {
        await service.cancel(checklistItemId: checklistItemId)
    }

    public func rescheduleAll(for checklistItems: [ChecklistItem]) async {
        for checklistItem in checklistItems {
            await schedule(for: checklistItem)
        }
    }

    public func requestAuthorization() async -> Bool {
        (try? await service.requestAuthorization()) ?? false
    }

    public func notificationPermission() async -> NotificationPermission {
        await service.notificationPermission()
    }
}
