import Core
import Foundation

/// Schedules and cancels a habit's local reminders. Defined without any `UserNotifications`
/// dependency so the Domain stays framework-free; the concrete implementation lives in `Data`.
public protocol ReminderService: Sendable {
    /// Requests notification authorization. Returns whether permission was granted.
    func requestAuthorization() async throws -> Bool

    /// Schedules the reminders described by `request`, replacing any existing reminders for the
    /// same habit first (idempotent — safe to call on every create/update).
    func schedule(_ request: ReminderRequest) async throws

    /// Cancels all pending reminders for `habitId`.
    func cancel(habitId: UUID) async

    /// The number of pending reminders currently scheduled.
    func pendingCount() async -> Int
}
