package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.day
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDetailService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.checklistitem.presentation.ChecklistItemViewModel.Mode
import co.kndev.dailyquest.core.domain.ChecklistItem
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

// Ported: the create, validation, schedule, Not scheduled today, cue time, load, save, archive and delete cases. The
// progress, heatmap, streak, weekly % and history-range cases arrive with the stat tiles and Heatmap that show them.
//
// Dropped: `cueDate bridges draft cue components to and from a Date for the picker`. SwiftUI's DatePicker works in
// Date; Material's time picker reads and writes hour and minute, which a LocalTime holds directly, so there is no
// bridge to test.
//
// Dropped: `edit-mode load seeds the draft and populates progress in a single pass`. Its point is the progress, which
// this slice does not compute; the draft seeding is `edit-mode load seeds schedule and details from the fetched task`.
//
// Adapted: the ViewModel loads when it is built, so a rotation can't reload over the person's edits; the load cases
// build the SUT and assert, with no load call. The progress assertions drop until the progress slice.
//
// Adapted: save, archive and delete report through UiState, as the ViewModel sends no events. Succeeding is isSaved,
// isArchived or isDeleted; failing or doing nothing leaves it false.
//
// Adapted: `create mode load is a no-op — no progress, no fetch` swaps the title's colon for a dash, as a JVM method
// name cannot hold a colon.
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

    @Test
    fun `create mode starts invalid with an empty-title error`() {
        val sut = makeSUT()

        assertFalse(sut.uiState.value.isValid)
        assertTrue(ChecklistItemValidationError.EMPTY_TITLE in sut.uiState.value.validationErrors)
        assertFalse(sut.uiState.value.isEditing)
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
    fun `not-scheduled-today applies in edit mode, with no isEditing gate`() {
        val checklistItem = makeChecklistItem(schedule = Schedule.Weekdays(setOf(Weekday.TUESDAY)))

        val sut = makeSUT(mode = Mode.Edit(checklistItem.id), detail = makeDetailService(returning = checklistItem))

        assertTrue(sut.uiState.value.isEditing)
        assertTrue(sut.uiState.value.isNotScheduledToday)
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

    // load (edit)

    // Adapted: also checks the Cue time is seeded, which this slice's acceptance criteria edit.
    @Test
    fun `edit-mode load seeds schedule and details from the fetched task`() {
        val checklistItem = makeChecklistItem(
            title = "Meditate",
            details = "Calm",
            schedule = Schedule.Weekdays(setOf(Weekday.TUESDAY)),
            cueTime = LocalTime.of(6, 30),
        )
        val detail = makeDetailService(returning = checklistItem)

        val sut = makeSUT(mode = Mode.Edit(checklistItem.id), detail = detail)

        assertTrue(sut.uiState.value.isEditing)
        assertEquals("Meditate", sut.uiState.value.draft.title)
        assertEquals("Calm", sut.uiState.value.draft.details)
        assertFalse(sut.uiState.value.isDaily)
        assertTrue(sut.uiState.value.isSelected(Weekday.TUESDAY))
        assertEquals(LocalTime.of(6, 30), sut.uiState.value.draft.cueTime)
        assertEquals(listOf(checklistItem.id), detail.requestedChecklistItemIds)
    }

    @Test
    fun `an unknown task leaves the view model in its empty state`() {
        val sut = makeSUT(mode = Mode.Edit(UUID.randomUUID()))

        assertTrue(sut.uiState.value.draft.title.isEmpty())
    }

    @Test
    fun `create mode load is a no-op — no progress, no fetch`() {
        val detail = SpyChecklistItemDetailService()

        val sut = makeSUT(detail = detail)

        assertTrue(detail.requestedChecklistItemIds.isEmpty())
        assertEquals(ChecklistItemDraft(), sut.uiState.value.draft)
    }

    // save (edit)

    @Test
    fun `save in edit mode updates the task preserving id and createdAt`() {
        val createdAt = Instant.ofEpochSecond(1000)
        val checklistItem = makeChecklistItem(title = "Meditate", schedule = Schedule.Daily, createdAt = createdAt)
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(mode = Mode.Edit(checklistItem.id), detail = makeDetailService(returning = checklistItem), editor = editor)

        sut.setTitle("Meditate longer")
        sut.save()

        assertTrue(sut.uiState.value.isSaved)
        assertTrue(editor.created.isEmpty())
        assertEquals(1, editor.updated.size)
        assertEquals(checklistItem.id, editor.updated.first().id)
        assertEquals("Meditate longer", editor.updated.first().title)
        assertEquals(createdAt, editor.updated.first().createdAt)
    }

    @Test
    fun `save in edit mode does nothing when no task was loaded`() {
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(mode = Mode.Edit(UUID.randomUUID()), editor = editor)

        sut.setTitle("Valid title")
        sut.save()

        assertFalse(sut.uiState.value.isSaved)
        assertTrue(editor.updated.isEmpty())
        assertTrue(editor.created.isEmpty())
    }

    // archive

    @Test
    fun `archive forwards the id to the editor service in edit mode`() {
        val id = UUID.randomUUID()
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(mode = Mode.Edit(id), editor = editor)

        sut.archive()

        assertTrue(sut.uiState.value.isArchived)
        assertEquals(listOf(id), editor.archivedIds)
    }

    @Test
    fun `archive is a no-op in create mode`() {
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(editor = editor)

        sut.archive()

        assertFalse(sut.uiState.value.isArchived)
        assertTrue(editor.archivedIds.isEmpty())
    }

    // delete

    @Test
    fun `delete forwards the id to the editor service in edit mode`() {
        val id = UUID.randomUUID()
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(mode = Mode.Edit(id), editor = editor)

        sut.delete()

        assertTrue(sut.uiState.value.isDeleted)
        assertEquals(listOf(id), editor.deletedIds)
    }

    @Test
    fun `delete is a no-op in create mode`() {
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(editor = editor)

        sut.delete()

        assertFalse(sut.uiState.value.isDeleted)
        assertTrue(editor.deletedIds.isEmpty())
    }

    // Helpers

    private fun makeSUT(
        mode: Mode = Mode.Create,
        detail: SpyChecklistItemDetailService = SpyChecklistItemDetailService(),
        editor: SpyChecklistItemEditorService = SpyChecklistItemEditorService(),
    ) =
        ChecklistItemViewModel(
            mode = mode,
            detailService = detail,
            editorService = editor,
            clock = Clock.fixed(day(0).atTime(12, 0).toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
            zone = ZoneOffset.UTC,
        )

    private fun makeDetailService(returning: ChecklistItem) =
        SpyChecklistItemDetailService().apply { checklistItemToReturn = returning }

    private fun makeChecklistItem(
        title: String = "Read",
        details: String? = null,
        schedule: Schedule,
        cueTime: LocalTime? = null,
        createdAt: Instant = Instant.EPOCH,
    ) = ChecklistItem(
        id = UUID.randomUUID(),
        title = title,
        details = details,
        schedule = schedule,
        cueTime = cueTime,
        createdAt = createdAt,
    )
}

private class SampleError : Exception()

private class SpyChecklistItemDetailService : ChecklistItemDetailService {
    var checklistItemToReturn: ChecklistItem? = null
    val requestedChecklistItemIds = mutableListOf<UUID>()

    override suspend fun checklistItem(id: UUID): ChecklistItem? {
        requestedChecklistItemIds += id
        return checklistItemToReturn
    }
}

private class SpyChecklistItemEditorService : ChecklistItemEditorService {
    var createError: Exception? = null
    val created = mutableListOf<ChecklistItemDraft>()
    val updated = mutableListOf<ChecklistItem>()
    val archivedIds = mutableListOf<UUID>()
    val deletedIds = mutableListOf<UUID>()

    override suspend fun create(draft: ChecklistItemDraft): ChecklistItem {
        created += draft
        createError?.let { throw it }
        return ChecklistItem(id = UUID.randomUUID(), title = draft.title, schedule = draft.schedule, createdAt = Instant.EPOCH)
    }

    override suspend fun update(checklistItem: ChecklistItem) {
        updated += checklistItem
    }

    override suspend fun archive(id: UUID) {
        archivedIds += id
    }

    override suspend fun delete(id: UUID) {
        deletedIds += id
    }
}
