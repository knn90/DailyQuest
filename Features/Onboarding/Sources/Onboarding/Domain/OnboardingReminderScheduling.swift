import Core

/// Reminder capability the onboarding flow needs, kept as a protocol so the Onboarding module stays
/// independent of the Reminders module — the app adapts it onto `ReminderScheduler`.
public protocol OnboardingReminderScheduling: Sendable {
    /// Requests notification permission. Returns whether it was granted.
    func requestAuthorization() async -> Bool
    /// Schedules reminders for the given tasks (those with a cue time).
    func schedule(for checklistItems: [ChecklistItem]) async
}
