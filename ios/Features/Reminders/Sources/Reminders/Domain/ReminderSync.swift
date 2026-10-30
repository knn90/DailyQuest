import Core
import Foundation

/// Reschedules Reminders for every Active task: at launch, and whenever notification permission
/// turns allowed (system prompt, back from `Open Settings`, or the Settings app directly), so
/// Cue times kept while permission was missing fire without waiting for the next launch.
/// Never asks on its own: `syncOnLaunch()` and `syncOnBecomingActive()` only read permission, and
/// `requestAuthorization()` is only for a user action that needs notifications.
public actor ReminderSync {
    private let scheduler: ReminderScheduler
    private let activeChecklistItems: @Sendable () async -> [ChecklistItem]
    /// The permission at the last read; `nil` until launch reads it.
    private var lastPermission: NotificationPermission?

    public init(
        scheduler: ReminderScheduler,
        activeChecklistItems: @escaping @Sendable () async -> [ChecklistItem]
    ) {
        self.scheduler = scheduler
        self.activeChecklistItems = activeChecklistItems
    }

    /// The OS can drop pending notifications, so launch always reschedules.
    public func syncOnLaunch() async {
        lastPermission = await scheduler.notificationPermission()
        await rescheduleAll()
    }

    /// Permission can change while the app is in the background, e.g. in the Settings app.
    public func syncOnBecomingActive() async {
        await rescheduleAllIfPermissionTurnedAllowed()
    }

    /// Shows the system prompt. Returns whether permission was granted. Call only from a user
    /// action that needs notifications, e.g. switching `Remind me` on. Once permission turns
    /// allowed, reschedules Reminders for every Active task; becoming active as the prompt closes
    /// doesn't cause a second reschedule.
    public func requestAuthorization() async -> Bool {
        let granted = await scheduler.requestAuthorization()
        await rescheduleAllIfPermissionTurnedAllowed()
        return granted
    }

    private func rescheduleAllIfPermissionTurnedAllowed() async {
        let permission = await scheduler.notificationPermission()
        // Swapped with no suspension in between, so overlapping calls see one transition between them.
        let previous = lastPermission
        lastPermission = permission
        guard let previous, previous != .allowed, permission == .allowed else { return }
        await rescheduleAll()
    }

    private func rescheduleAll() async {
        await scheduler.rescheduleAll(for: await activeChecklistItems())
    }
}
