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
    static let everyDayToggle = "Every day"
    static let repeatUnitLabel = "Repeat every"
    static let startDayLabel = "Starts"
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

    static func repeatUnitOption(_ unit: ScheduleInterval.Unit) -> String {
        switch unit {
        case .week: "Week"
        case .month: "Month"
        case .year: "Year"
        }
    }

    static func titleTooLongMessage(maxLength: Int) -> String {
        "Keep the title to \(maxLength) characters or fewer."
    }
}
