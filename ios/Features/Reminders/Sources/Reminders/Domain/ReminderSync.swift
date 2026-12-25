import Core
import Foundation

public actor ReminderSync {
    private let scheduler: ReminderScheduler
    private let activeChecklistItems: @Sendable () async -> [ChecklistItem]
    private var latestReschedule: Task<Void, Never>?

    public init(
        scheduler: ReminderScheduler,
        activeChecklistItems: @escaping @Sendable () async -> [ChecklistItem]
    ) {
        self.scheduler = scheduler
        self.activeChecklistItems = activeChecklistItems
    }

    public func syncOnLaunch() async {
        await rescheduleAll()
    }

    public func syncOnBecomingActive() async {
        await rescheduleAll()
    }

    public func requestAuthorization() async -> Bool {
        let granted = await scheduler.requestAuthorization()
        if granted {
            await rescheduleAll()
        }
        return granted
    }

    public func rescheduleAll() async {
        let previous = latestReschedule
        let reschedule = Task { [scheduler, activeChecklistItems] in
            await previous?.value
            await scheduler.rescheduleAll(for: await activeChecklistItems())
        }
        latestReschedule = reschedule
        await reschedule.value
    }
}
