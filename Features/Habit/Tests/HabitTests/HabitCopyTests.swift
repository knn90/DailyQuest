import Testing
@testable import Habit

@Suite("HabitCopy")
struct HabitCopyTests {
    @Test("navigation titles say task")
    func navigationTitles() {
        #expect(HabitCopy.newTitle == "New Task")
        #expect(HabitCopy.editTitle == "Edit Task")
    }

    @Test("details section reads Task, Title and Description")
    func detailsSection() {
        #expect(HabitCopy.taskSectionHeader == "Task")
        #expect(HabitCopy.titlePlaceholder == "Title")
        #expect(HabitCopy.detailsPlaceholder == "Description")
    }

    @Test("archive and delete buttons say task")
    func archiveAndDeleteButtons() {
        #expect(HabitCopy.archiveButton == "Archive task")
        #expect(HabitCopy.deleteButton == "Delete task")
        #expect(HabitCopy.confirmDeleteButton == "Delete")
    }

    @Test("toolbar buttons read Cancel and Save")
    func toolbarButtons() {
        #expect(HabitCopy.cancelButton == "Cancel")
        #expect(HabitCopy.saveButton == "Save")
    }

    @Test("stats and heatmap labels are unchanged")
    func statsAndHeatmap() {
        #expect(HabitCopy.currentStreak == "Current streak")
        #expect(HabitCopy.bestStreak == "Best streak")
        #expect(HabitCopy.lastSevenDays == "Last 7 days")
        #expect(HabitCopy.noCompletionRate == "—")
        #expect(HabitCopy.heatmapHeader == "Last 18 weeks")
    }

    @Test("schedule section labels")
    func scheduleSection() {
        #expect(HabitCopy.scheduleHeader == "Schedule")
        #expect(HabitCopy.everyDayToggle == "Every day")
        #expect(HabitCopy.notScheduledToday == "Not scheduled today")
    }

    @Test("reminder section labels")
    func reminderSection() {
        #expect(HabitCopy.reminderHeader == "Reminder")
        #expect(HabitCopy.remindMeToggle == "Remind me")
        #expect(HabitCopy.reminderTimeLabel == "Time")
    }

    @Test("validation messages")
    func validationMessages() {
        #expect(HabitCopy.emptyTitleMessage == "Give the task a title.")
        #expect(HabitCopy.titleTooLongMessage(maxLength: 80) == "Keep the title to 80 characters or fewer.")
        #expect(HabitCopy.noWeekdaySelectedMessage == "Pick at least one day.")
    }
}
