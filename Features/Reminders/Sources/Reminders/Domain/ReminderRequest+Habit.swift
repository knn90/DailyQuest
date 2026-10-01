import Core
import Foundation

public extension ReminderRequest {
    /// Builds a reminder request from a task, or `nil` when the task has no cue time — a reminder
    /// needs a concrete fire time, so cue-less tasks get no request. The body is the task's
    /// Description, and a task without one gets a reminder with no body.
    init?(habit: Habit) {
        guard let cueTime = habit.cueTime else { return nil }
        self.init(
            habitId: habit.id,
            title: habit.title,
            body: habit.details,
            schedule: habit.schedule,
            cueTime: cueTime
        )
    }
}
