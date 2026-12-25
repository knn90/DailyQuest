import Testing
import Core
@testable import ChecklistItem

@Suite("ChecklistItemCopy")
struct ChecklistItemCopyTests {
    @Test("navigation titles say task")
    func navigationTitles() {
        #expect(ChecklistItemCopy.newTitle == "New Task")
        #expect(ChecklistItemCopy.editTitle == "Edit Task")
    }

    @Test("details section reads Task, Title and Description")
    func detailsSection() {
        #expect(ChecklistItemCopy.taskSectionHeader == "Task")
        #expect(ChecklistItemCopy.titlePlaceholder == "Title")
        #expect(ChecklistItemCopy.detailsPlaceholder == "Description")
    }

    @Test("archive and delete buttons say task")
    func archiveAndDeleteButtons() {
        #expect(ChecklistItemCopy.archiveButton == "Archive task")
        #expect(ChecklistItemCopy.deleteButton == "Delete task")
        #expect(ChecklistItemCopy.confirmDeleteButton == "Delete")
    }

    @Test("toolbar buttons read Cancel and Save")
    func toolbarButtons() {
        #expect(ChecklistItemCopy.cancelButton == "Cancel")
        #expect(ChecklistItemCopy.saveButton == "Save")
    }

    @Test("stats and heatmap labels are unchanged")
    func statsAndHeatmap() {
        #expect(ChecklistItemCopy.currentStreak == "Current streak")
        #expect(ChecklistItemCopy.bestStreak == "Best streak")
        #expect(ChecklistItemCopy.lastSevenDays == "Last 7 days")
        #expect(ChecklistItemCopy.noCompletionRate == "—")
        #expect(ChecklistItemCopy.heatmapHeader == "Last 18 weeks")
    }

    @Test("schedule section labels")
    func scheduleSection() {
        #expect(ChecklistItemCopy.scheduleHeader == "Schedule")
        #expect(ChecklistItemCopy.dailyChip == "Daily")
        #expect(ChecklistItemCopy.weeklyChip == "Weekly")
        #expect(ChecklistItemCopy.startsLabel == "Starts")
        #expect(ChecklistItemCopy.notScheduledToday == "Not scheduled today")
    }

    @Test("stepper reads every N units, singular at 1")
    func stepperCopy() {
        #expect(ChecklistItemCopy.every(1, .day) == "Every day")
        #expect(ChecklistItemCopy.every(3, .day) == "Every 3 days")
        #expect(ChecklistItemCopy.every(1, .week([])) == "Every week")
        #expect(ChecklistItemCopy.every(2, .week([])) == "Every 2 weeks")
        #expect(ChecklistItemCopy.every(1, .month) == "Every month")
        #expect(ChecklistItemCopy.every(6, .month) == "Every 6 months")
        #expect(ChecklistItemCopy.every(1, .year) == "Every year")
        #expect(ChecklistItemCopy.every(2, .year) == "Every 2 years")
    }

    @Test("reminder section labels")
    func reminderSection() {
        #expect(ChecklistItemCopy.reminderHeader == "Reminder")
        #expect(ChecklistItemCopy.remindMeToggle == "Remind me")
        #expect(ChecklistItemCopy.reminderTimeLabel == "Time")
    }

    @Test("notifications off alert")
    func notificationsOffAlert() {
        #expect(ChecklistItemCopy.notificationsOffTitle == "Notifications are off")
        #expect(ChecklistItemCopy.notificationsOffMessage == "Turn on notifications in Settings to get Reminders.")
        #expect(ChecklistItemCopy.openSettingsButton == "Open Settings")
        #expect(ChecklistItemCopy.notNowButton == "Not Now")
    }

    @Test("validation messages")
    func validationMessages() {
        #expect(ChecklistItemCopy.emptyTitleMessage == "Give the task a title.")
        #expect(ChecklistItemCopy.titleTooLongMessage(maxLength: 80) == "Keep the title to 80 characters or fewer.")
        #expect(ChecklistItemCopy.noWeekdaySelectedMessage == "Pick at least one day.")
    }
}
