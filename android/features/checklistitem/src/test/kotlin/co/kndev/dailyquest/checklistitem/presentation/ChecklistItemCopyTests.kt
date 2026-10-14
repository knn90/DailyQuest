package co.kndev.dailyquest.checklistitem.presentation

import org.junit.Assert.assertEquals
import org.junit.Test

// Ported: the title, field, schedule and reminder cases. Archive, delete, stats and heatmap copy arrive with the slices
// that show them.
class ChecklistItemCopyTests {
    @Test
    fun `navigation titles say task`() {
        assertEquals("New Task", ChecklistItemCopy.newTitle)
        assertEquals("Edit Task", ChecklistItemCopy.editTitle)
    }

    @Test
    fun `details section reads Task, Title and Description`() {
        assertEquals("Task", ChecklistItemCopy.taskSectionHeader)
        assertEquals("Title", ChecklistItemCopy.titlePlaceholder)
        assertEquals("Description", ChecklistItemCopy.detailsPlaceholder)
    }

    @Test
    fun `toolbar buttons read Cancel and Save`() {
        assertEquals("Cancel", ChecklistItemCopy.cancelButton)
        assertEquals("Save", ChecklistItemCopy.saveButton)
    }

    @Test
    fun `schedule section labels`() {
        assertEquals("Schedule", ChecklistItemCopy.scheduleHeader)
        assertEquals("Every day", ChecklistItemCopy.everyDayToggle)
        assertEquals("Not scheduled today", ChecklistItemCopy.notScheduledToday)
    }

    @Test
    fun `reminder section labels`() {
        assertEquals("Reminder", ChecklistItemCopy.reminderHeader)
        assertEquals("Remind me", ChecklistItemCopy.remindMeToggle)
        assertEquals("Time", ChecklistItemCopy.reminderTimeLabel)
    }

    @Test
    fun `validation messages`() {
        assertEquals("Give the task a title.", ChecklistItemCopy.emptyTitleMessage)
        assertEquals("Keep the title to 80 characters or fewer.", ChecklistItemCopy.titleTooLongMessage(maxLength = 80))
        assertEquals("Pick at least one day.", ChecklistItemCopy.noWeekdaySelectedMessage)
    }
}
