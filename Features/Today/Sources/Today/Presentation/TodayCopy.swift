/// Today's wording, and its preview names, kept in one place so the views read it rather than inline it.
enum TodayCopy {
    static let addTaskAccessibilityLabel = "Add task"
    static let emptyStateTitle = "No tasks yet"
    static let emptyStateMessage = "Add a task to start a streak."
    static let previewWithTasks = "With tasks"
    static let previewNoTasks = "No tasks yet"

    static func notScheduledAccessibilityLabel(count: Int) -> String {
        "Not scheduled today, \(count) \(count == 1 ? "task" : "tasks")"
    }
}
