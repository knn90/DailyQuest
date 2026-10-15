package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.checklistitem.day
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.time.Clock
import java.time.Instant
import java.time.LocalTime
import java.time.ZoneOffset
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

// Ported: the create, validation, schedule, Not scheduled today, cue time and save cases. The edit-mode Not scheduled
// today case, load, progress, archive and delete cases arrive with the slices that build them; create mode has no load,
// archive or delete yet.
//
// Dropped: `cueDate bridges draft cue components to and from a Date for the picker`. SwiftUI's DatePicker works in
// Date; Material's time picker reads and writes hour and minute, which a LocalTime holds directly, so there is no
// bridge to test.
@OptIn(ExperimentalCoroutinesApi::class)
class ChecklistItemViewModelTests {
    @Before
    fun setUp() {
        Dispatchers.setMain(UnconfinedTestDispatcher())
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    // create mode: validation

    // Adapted: drops the isEditing assertion. This slice has create mode only.
    @Test
    fun `create mode starts invalid with an empty-title error`() {
        val sut = makeSUT()

        assertFalse(sut.uiState.value.isValid)
        assertTrue(ChecklistItemValidationError.EMPTY_TITLE in sut.uiState.value.validationErrors)
    }

    @Test
    fun `an empty title asks for a task title`() {
        val sut = makeSUT()

        val error = sut.uiState.value.validationErrors.first()

        assertEquals("Give the task a title.", error.message)
    }

    @Test
    fun `a non-empty title makes the draft valid`() {
        val sut = makeSUT()

        sut.setTitle("Read")

        assertTrue(sut.uiState.value.isValid)
        assertTrue(sut.uiState.value.validationErrors.isEmpty())
    }

    @Test
    fun `details sets the draft's details`() {
        val sut = makeSUT()

        sut.setDetails("Reader")

        assertEquals("Reader", sut.uiState.value.draft.details)
    }

    @Test
    fun `clearing details leaves the draft without details`() {
        val sut = makeSUT()
        sut.setDetails("Reader")

        sut.setDetails("")

        assertNull(sut.uiState.value.draft.details)
    }

    // schedule

    @Test
    fun `schedule defaults to daily`() {
        val sut = makeSUT()

        assertTrue(sut.uiState.value.isDaily)
    }

    @Test
    fun `switching off daily yields an empty weekday set that fails validation`() {
        val sut = makeSUT()
        sut.setTitle("Gym")

        sut.setDaily(false)

        assertFalse(sut.uiState.value.isDaily)
        assertFalse(sut.uiState.value.isValid)
        assertTrue(ChecklistItemValidationError.NO_WEEKDAY_SELECTED in sut.uiState.value.validationErrors)
    }

    @Test
    fun `toggling weekdays adds and removes days`() {
        val sut = makeSUT()
        sut.setTitle("Gym")
        sut.setDaily(false)

        sut.toggle(Weekday.MONDAY)
        sut.toggle(Weekday.FRIDAY)

        assertTrue(sut.uiState.value.isSelected(Weekday.MONDAY))
        assertTrue(sut.uiState.value.isSelected(Weekday.FRIDAY))
        assertEquals(Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.FRIDAY)), sut.uiState.value.draft.schedule)

        sut.toggle(Weekday.MONDAY)

        assertFalse(sut.uiState.value.isSelected(Weekday.MONDAY))
        assertEquals(Schedule.Weekdays(setOf(Weekday.FRIDAY)), sut.uiState.value.draft.schedule)
    }

    @Test
    fun `switching back to daily clears the weekday selection`() {
        val sut = makeSUT()
        sut.setDaily(false)
        sut.toggle(Weekday.MONDAY)

        sut.setDaily(true)

        assertEquals(Schedule.Daily, sut.uiState.value.draft.schedule)
    }

    @Test
    fun `switching daily on then off again restores the previous weekday selection`() {
        val sut = makeSUT()
        sut.setDaily(false)
        sut.toggle(Weekday.MONDAY)
        sut.toggle(Weekday.FRIDAY)

        sut.setDaily(true)
        sut.setDaily(false)

        assertEquals(Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.FRIDAY)), sut.uiState.value.draft.schedule)
        assertTrue(sut.uiState.value.isSelected(Weekday.MONDAY))
        assertTrue(sut.uiState.value.isSelected(Weekday.FRIDAY))
    }

    // not scheduled today
    //
    // Today is day(0), a Monday, across the SUT helpers below.

    @Test
    fun `a weekday selection excluding today reports not scheduled today`() {
        val sut = makeSUT()
        sut.setDaily(false)

        sut.toggle(Weekday.TUESDAY)

        assertTrue(sut.uiState.value.isNotScheduledToday)
    }

    @Test
    fun `a weekday selection including today reports scheduled today`() {
        val sut = makeSUT()
        sut.setDaily(false)

        sut.toggle(Weekday.MONDAY)

        assertFalse(sut.uiState.value.isNotScheduledToday)
    }

    @Test
    fun `a daily schedule is never reported as not scheduled today`() {
        val sut = makeSUT()

        assertTrue(sut.uiState.value.isDaily)
        assertFalse(sut.uiState.value.isNotScheduledToday)
    }

    @Test
    fun `an empty weekday selection reports not scheduled today`() {
        val sut = makeSUT()

        sut.setDaily(false)

        assertTrue(sut.uiState.value.isNotScheduledToday)
    }

    // cue time

    @Test
    fun `cue time is off by default and can be set and cleared`() {
        val sut = makeSUT()

        assertFalse(sut.uiState.value.hasCueTime)
        assertNull(sut.uiState.value.draft.cueTime)

        sut.setHasCueTime(true)

        assertNotNull(sut.uiState.value.draft.cueTime)

        sut.setCueTime(LocalTime.of(7, 15))

        assertEquals(LocalTime.of(7, 15), sut.uiState.value.draft.cueTime)

        sut.setHasCueTime(false)

        assertNull(sut.uiState.value.draft.cueTime)
    }

    // save (create)
    //
    // Adapted: save reports through UiState, as the ViewModel sends no events. Succeeding is isSaved; failing leaves
    // it false.

    @Test
    fun `save in create mode forwards the draft to the editor service and succeeds`() {
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(editor = editor)
        sut.setTitle("Read")
        sut.setDetails("Reader")

        sut.save()

        assertTrue(sut.uiState.value.isSaved)
        assertEquals(1, editor.created.size)
        assertEquals("Read", editor.created.first().title)
        assertEquals("Reader", editor.created.first().details)
    }

    @Test
    fun `save does nothing when the draft is invalid`() {
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(editor = editor)

        sut.save()

        assertFalse(sut.uiState.value.isSaved)
        assertTrue(editor.created.isEmpty())
    }

    @Test
    fun `save returns false when the editor service throws`() {
        val editor = SpyChecklistItemEditorService()
        editor.createError = SampleError()
        val sut = makeSUT(editor = editor)
        sut.setTitle("Read")

        sut.save()

        assertFalse(sut.uiState.value.isSaved)
    }

    // Helpers

    private fun makeSUT(editor: SpyChecklistItemEditorService = SpyChecklistItemEditorService()) =
        ChecklistItemViewModel(
            editorService = editor,
            clock = Clock.fixed(day(0).atTime(12, 0).toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
            zone = ZoneOffset.UTC,
        )
}

private class SampleError : Exception()

private class SpyChecklistItemEditorService : ChecklistItemEditorService {
    var createError: Exception? = null
    val created = mutableListOf<ChecklistItemDraft>()

    override suspend fun create(draft: ChecklistItemDraft): ChecklistItem {
        created += draft
        createError?.let { throw it }
        return ChecklistItem(id = UUID.randomUUID(), title = draft.title, schedule = draft.schedule, createdAt = Instant.EPOCH)
    }

    override suspend fun update(checklistItem: ChecklistItem) = Unit

    override suspend fun archive(id: UUID) = Unit

    override suspend fun delete(id: UUID) = Unit
}
