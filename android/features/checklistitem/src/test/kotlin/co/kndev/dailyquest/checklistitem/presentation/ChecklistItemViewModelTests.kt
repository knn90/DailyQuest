package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import java.time.Instant
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

// Ported: the create, validation and save cases. Weekday, Not scheduled today, cue time, edit-mode, load, progress,
// archive and delete cases arrive with the slices that build them; create mode has no load, archive or delete yet.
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

    // Adapted: drops the isEditing assertion, as this slice has create mode only. Adds that the error stays hidden
    // until Save; see android/DESIGN.md.
    @Test
    fun `create mode starts invalid with an empty-title error`() {
        val sut = makeSUT()

        assertNull(sut.uiState.value.titleError)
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

    // Adapted: reads the draft's Schedule, as the "Every day" switch arrives with the Schedule section.
    @Test
    fun `schedule defaults to daily`() {
        val sut = makeSUT()

        assertEquals(Schedule.Daily, sut.uiState.value.draft.schedule)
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

    // Adapted: also asserts the errors are now shown, as Android shows them once Save is tapped rather than
    // disabling Save.
    @Test
    fun `save does nothing when the draft is invalid`() {
        val editor = SpyChecklistItemEditorService()
        val sut = makeSUT(editor = editor)

        sut.save()

        assertFalse(sut.uiState.value.isSaved)
        assertTrue(editor.created.isEmpty())
        assertEquals("Give the task a title.", sut.uiState.value.titleError)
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
        ChecklistItemViewModel(editorService = editor)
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
}
