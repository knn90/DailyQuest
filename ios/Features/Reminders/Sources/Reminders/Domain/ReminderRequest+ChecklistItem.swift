import Core
import Foundation

public extension ReminderRequest {
    /// Builds a reminder request from a task, or `nil` when the task has no cue time — a reminder
    /// needs a concrete fire time, so cue-less tasks get no request. The body is the task's
    /// Description, and a task without one gets a reminder with no body.
    init?(checklistItem: ChecklistItem) {
        guard let cueTime = checklistItem.cueTime else { return nil }
        self.init(
            checklistItemId: checklistItem.id,
            title: checklistItem.title,
            body: checklistItem.details,
            schedule: checklistItem.schedule,
            cueTime: cueTime
        )
    }
}
