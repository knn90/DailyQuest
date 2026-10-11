package co.kndev.dailyquest.checklistitem.presentation

import org.junit.Assert.assertEquals
import org.junit.Test

// Ported: the title and field cases. Archive, delete, stats, heatmap, schedule and reminder copy arrive with the
// slices that show them.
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
    fun `validation messages`() {
        assertEquals("Give the task a title.", ChecklistItemCopy.emptyTitleMessage)
        assertEquals("Keep the title to 80 characters or fewer.", ChecklistItemCopy.titleTooLongMessage(maxLength = 80))
        assertEquals("Pick at least one day.", ChecklistItemCopy.noWeekdaySelectedMessage)
    }
}
