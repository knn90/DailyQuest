import Core
import Foundation

/// Translates habit lifecycle into `ReminderService` calls. Scheduling is best-effort — failures
/// are swallowed so a habit edit is never blocked by the notification center.
public struct ReminderScheduler: Sendable {
    private let service: ReminderService

    public init(service: ReminderService) {
        self.service = service
    }

    /// (Re)schedules the habit's reminders, or cancels them if the habit has no cue time (e.g. the
    /// cue was cleared on edit).
    public func schedule(for habit: Habit) async {
        guard let request = ReminderRequest(habit: habit) else {
            await service.cancel(habitId: habit.id)
            return
        }
        try? await service.schedule(request)
    }

    public func cancel(habitId: UUID) async {
        await service.cancel(habitId: habitId)
    }

    public func rescheduleAll(for habits: [Habit]) async {
        for habit in habits {
            await schedule(for: habit)
        }
    }

    public func requestAuthorization() async -> Bool {
        (try? await service.requestAuthorization()) ?? false
    }
}
