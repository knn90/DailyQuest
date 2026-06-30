import Core
import Foundation

public extension ReminderRequest {
    /// Builds a reminder request from a habit, or `nil` when the habit has no cue time — a reminder
    /// needs a concrete fire time, so cue-less habits get no request. The body uses the habit's
    /// action-oriented tiny version, falling back to its title.
    init?(habit: Habit) {
        guard let cueTime = habit.cueTime else { return nil }
        self.init(
            habitId: habit.id,
            title: habit.title,
            body: habit.tinyVersion ?? habit.title,
            schedule: habit.schedule,
            cueTime: cueTime
        )
    }
}
