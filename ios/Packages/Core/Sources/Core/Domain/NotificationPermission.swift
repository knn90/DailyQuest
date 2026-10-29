/// Whether DailyQuest may deliver Reminders. Shared so the Reminders module can report it and the
/// task editor can act on it without depending on each other.
public enum NotificationPermission: Equatable, Sendable {
    /// The user hasn't been asked yet, so the system prompt can still be shown.
    case notDetermined
    case allowed
    /// The system won't prompt again; only the Settings app can turn notifications on.
    case denied
}
