package co.kndev.dailyquest.checklistitem.domain

import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import java.time.LocalTime
import org.junit.Test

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

    @Test
    fun `a weekday schedule with a selected day is valid`() {
        val sut = makeSUT(title = "Read", schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)))

        assertTrue(sut.isValid)
    }

    @Test
    fun `a weekday schedule with no selected day is invalid`() {
        val sut = makeSUT(title = "Read", schedule = Schedule.Weekdays(emptySet()))

        assertEquals(listOf(ChecklistItemValidationError.NO_WEEKDAY_SELECTED), sut.validationErrors)
    }

    @Test
    fun `every violation is reported together`() {
        val sut = makeSUT(title = "  ", schedule = Schedule.Weekdays(emptySet()))

        assertEquals(
            setOf(ChecklistItemValidationError.EMPTY_TITLE, ChecklistItemValidationError.NO_WEEKDAY_SELECTED),
            sut.validationErrors.toSet(),
        )
    }

    @Test
    fun `a cue time is optional and does not affect validity`() {
        val withCue = makeSUT(title = "Read", cueTime = LocalTime.of(7, 0))
        val withoutCue = makeSUT(title = "Read")

        assertTrue(withCue.isValid)
        assertTrue(withoutCue.isValid)
    }

    // Adapted: the draft is immutable, so editing is a copy.
    @Test
    fun `editing the draft's title and schedule updates its validity`() {
        var sut = makeSUT()

        assertFalse(sut.isValid)

        sut = sut.copy(title = "Meditate", schedule = Schedule.Weekdays(setOf(Weekday.TUESDAY, Weekday.THURSDAY)))

        assertTrue(sut.isValid)
    }

    // Helpers

    private fun makeSUT() = ChecklistItemDraft()

    private fun makeSUT(title: String, schedule: Schedule = Schedule.Daily, cueTime: LocalTime? = null) =
        ChecklistItemDraft(title = title, schedule = schedule, cueTime = cueTime)
}
