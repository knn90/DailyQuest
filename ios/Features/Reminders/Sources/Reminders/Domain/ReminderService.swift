import Core
import Foundation

/// Schedules and cancels a task's local reminders. Defined without any `UserNotifications`
/// dependency so the Domain stays framework-free; the concrete implementation lives in `Data`.
public protocol ReminderService: Sendable {
    /// Requests notification authorization. Returns whether permission was granted.
    func requestAuthorization() async throws -> Bool

    /// The current notification permission, read without prompting.
    func notificationPermission() async -> NotificationPermission

    /// Schedules the reminders described by `request`, replacing any existing reminders for the
    /// same task first (idempotent — safe to call on every create/update).
    func schedule(_ request: ReminderRequest) async throws

    /// Cancels all pending reminders for `checklistItemId`.
    func cancel(checklistItemId: UUID) async

    /// The number of pending reminders currently scheduled.
    func pendingCount() async -> Int
}
