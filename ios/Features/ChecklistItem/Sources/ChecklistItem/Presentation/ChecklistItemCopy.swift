import Core

/// Every user-facing string in the task editor and detail, so the wording lives in one place.
enum ChecklistItemCopy {
    static let newTitle = "New Task"
    static let editTitle = "Edit Task"

    static let taskSectionHeader = "Task"
    static let titlePlaceholder = "Title"
    static let detailsPlaceholder = "Description"

    static let archiveButton = "Archive task"
    static let deleteButton = "Delete task"
    static let confirmDeleteButton = "Delete"
    static let cancelButton = "Cancel"
    static let saveButton = "Save"

    static let currentStreak = "Current streak"
    static let bestStreak = "Best streak"
    static let lastSevenDays = "Last 7 days"
    static let noCompletionRate = "—"
    static let heatmapHeader = "Last 18 weeks"

    static let scheduleHeader = "Schedule"
    static let dailyChip = "Daily"
    static let weeklyChip = "Weekly"
    static let startsLabel = "Starts"
    static let notScheduledToday = "Not scheduled today"

    static let reminderHeader = "Reminder"
    static let remindMeToggle = "Remind me"
    static let reminderTimeLabel = "Time"

    static let notificationsOffTitle = "Notifications are off"
    static let notificationsOffMessage = "Turn on notifications in Settings to get Reminders."
    static let openSettingsButton = "Open Settings"
    static let notNowButton = "Not Now"

    static let emptyTitleMessage = "Give the task a title."
    static let noWeekdaySelectedMessage = "Pick at least one day."

    static func every(_ count: Int, _ unit: Schedule.Unit) -> String {
        let name = switch unit {
        case .day: "day"
        case .week: "week"
        case .month: "month"
        case .year: "year"
        }
        return count == 1 ? "Every \(name)" : "Every \(count) \(name)s"
    }

    static func titleTooLongMessage(maxLength: Int) -> String {
        "Keep the title to \(maxLength) characters or fewer."
    }
}
