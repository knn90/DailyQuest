import Core

/// Notification permission the task editor needs for `Remind me`, kept as a protocol so the
/// ChecklistItem module stays independent of the Reminders module — the app adapts it onto
/// `ReminderScheduler`.
public protocol ChecklistItemNotificationPermission: Sendable {
    /// The current permission, read without prompting.
    func notificationPermission() async -> NotificationPermission
    /// Shows the system prompt. Returns whether permission was granted. Once granted, the app
    /// reschedules every Active task's Reminders, so Cue times kept while permission was missing
    /// (e.g. Starter tasks after `Maybe later`) fire without waiting for the next launch.
    func requestAuthorization() async -> Bool
}
