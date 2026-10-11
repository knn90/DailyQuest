package co.kndev.dailyquest.checklistitem.domain

import co.kndev.dailyquest.core.domain.Schedule
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

// Ported: the title and Description cases. The weekday, every-violation-together and validity-on-edit cases arrive
// with the Schedule section (Android 11); the cue-time case arrives with Reminders.
class ChecklistItemDraftTests {
    @Test
    fun `a default draft is daily, has an empty title and is invalid`() {
        val sut = makeSUT()

        assertTrue(sut.title.isEmpty())
        assertEquals(Schedule.Daily, sut.schedule)
        assertNull(sut.cueTime)
        assertFalse(sut.isValid)
        assertEquals(listOf(ChecklistItemValidationError.EMPTY_TITLE), sut.validationErrors)
    }

    @Test
    fun `a whitespace-only title counts as empty`() {
        val sut = makeSUT(title = "   \n ")

        assertEquals(listOf(ChecklistItemValidationError.EMPTY_TITLE), sut.validationErrors)
    }

    @Test
    fun `a title at the maximum length is valid`() {
        val sut = makeSUT(title = "a".repeat(80))

        assertTrue(sut.isValid)
    }

    @Test
    fun `a title over the maximum length is too long`() {
        val sut = makeSUT(title = "a".repeat(81))

        assertEquals(listOf(ChecklistItemValidationError.TITLE_TOO_LONG), sut.validationErrors)
    }

    @Test
    fun `a daily schedule with a title is valid`() {
        val sut = makeSUT(title = "Read", schedule = Schedule.Daily)

        assertTrue(sut.isValid)
    }

    // Helpers

    private fun makeSUT() = ChecklistItemDraft()

    private fun makeSUT(title: String, schedule: Schedule = Schedule.Daily) =
        ChecklistItemDraft(title = title, schedule = schedule)
}
