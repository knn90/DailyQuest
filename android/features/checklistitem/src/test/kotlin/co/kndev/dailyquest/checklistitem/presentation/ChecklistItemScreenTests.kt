package co.kndev.dailyquest.checklistitem.presentation

import android.provider.Settings
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTextReplacement
import co.kndev.dailyquest.checklistitem.day
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDetailService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import java.util.UUID
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

// Added: iOS has no UI test to port; the issues ask for the validation errors, closing, the save return, the
// weekday buttons' TalkBack labels, the Cue time row in the device's 12 or 24 hour format, the prefilled edit form,
// Archive, and Delete with its confirmation and Cancel.
@RunWith(RobolectricTestRunner::class)
class ChecklistItemScreenTests {
    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun `an empty title shows the error and Save is disabled`() {
        makeSUT(editor = SpyChecklistItemEditorService())

        composeRule.onNodeWithText("Give the task a title.").assertIsDisplayed()
        composeRule.onNodeWithText("Save").assertIsNotEnabled()
    }

    @Test
    fun `saving a titled draft creates the Task and closes`() {
        val editor = SpyChecklistItemEditorService()
        val closes = makeSUT(editor = editor)

        composeRule.onNodeWithText("Title").performTextInput("Read")
        composeRule.onNodeWithText("Save").performClick()
        composeRule.waitForIdle()

        assertEquals(listOf("Read"), editor.created.map { it.title })
        assertEquals(1, closes.count)
    }

    @Test
    fun `closing discards the draft without asking`() {
        val editor = SpyChecklistItemEditorService()
        val closes = makeSUT(editor = editor)

        composeRule.onNodeWithText("Title").performTextInput("Read")
        composeRule.onNodeWithContentDescription("Cancel").performClick()

        assertTrue(editor.created.isEmpty())
        assertEquals(1, closes.count)
    }

    @Test
    fun `the weekday buttons read full day names, Sunday first`() {
        makeSUT(editor = SpyChecklistItemEditorService())

        composeRule.onNodeWithText("Every day").performClick()

        val names = listOf("Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday")
        val lefts = names.map { name ->
            composeRule.onNodeWithContentDescription(name).assertIsDisplayed().fetchSemanticsNode().boundsInRoot.left
        }
        assertEquals(lefts.sorted(), lefts)
    }

    @Test
    fun `no weekday picked shows the error and Save is disabled until a day is picked`() {
        val editor = SpyChecklistItemEditorService()
        makeSUT(editor = editor)
        composeRule.onNodeWithText("Title").performTextInput("Gym")

        composeRule.onNodeWithText("Every day").performClick()

        composeRule.onNodeWithText("Pick at least one day.").assertIsDisplayed()
        composeRule.onNodeWithText("Save").assertIsNotEnabled()

        composeRule.onNodeWithContentDescription("Tuesday").performClick()

        composeRule.onNodeWithText("Pick at least one day.").assertDoesNotExist()
        composeRule.onNodeWithText("Save").assertIsEnabled()
    }

    @Test
    fun `switching the Reminder on shows the Cue time in the device's 12-hour format`() {
        setDeviceTimeFormat("12")
        makeSUT(editor = SpyChecklistItemEditorService())

        composeRule.onNodeWithText("Remind me").performScrollTo().performClick()

        composeRule.onNodeWithText("Time", substring = true).performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("9:00", substring = true).assertIsDisplayed()
        composeRule.onNodeWithText("AM", substring = true).assertIsDisplayed()
    }

    @Test
    fun `switching the Reminder on shows the Cue time in the device's 24-hour format`() {
        setDeviceTimeFormat("24")
        makeSUT(editor = SpyChecklistItemEditorService())

        composeRule.onNodeWithText("Remind me").performScrollTo().performClick()

        composeRule.onNodeWithText("09:00", substring = true).performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("AM", substring = true).assertDoesNotExist()
    }

    @Test
    fun `create mode has no Archive or Delete`() {
        makeSUT(editor = SpyChecklistItemEditorService())

        composeRule.onNodeWithText("New Task").assertIsDisplayed()
        composeRule.onNodeWithText("Archive task").assertDoesNotExist()
        composeRule.onNodeWithText("Delete task").assertDoesNotExist()
    }

    @Test
    fun `edit mode shows Edit Task with the form prefilled`() {
        makeSUT(editor = SpyChecklistItemEditorService(), editing = storedChecklistItem)

        composeRule.onNodeWithText("Edit Task").assertIsDisplayed()
        composeRule.onNodeWithText("Read").assertIsDisplayed()
        composeRule.onNodeWithText("Ten pages").assertIsDisplayed()
    }

    @Test
    fun `saving an edit updates the Task and closes`() {
        val editor = SpyChecklistItemEditorService()
        val closes = makeSUT(editor = editor, editing = storedChecklistItem)

        composeRule.onNodeWithText("Read").performTextReplacement("Read more")
        composeRule.onNodeWithText("Save").performClick()
        composeRule.waitForIdle()

        assertEquals(listOf("Read more"), editor.updated.map { it.title })
        assertEquals(1, closes.count)
    }

    @Test
    fun `Archive task archives the Task and closes without asking`() {
        val editor = SpyChecklistItemEditorService()
        val closes = makeSUT(editor = editor, editing = storedChecklistItem)

        composeRule.onNodeWithText("Archive task").performScrollTo().performClick()
        composeRule.waitForIdle()

        assertEquals(listOf(storedChecklistItem.id), editor.archivedIds)
        assertEquals(1, closes.count)
    }

    @Test
    fun `Delete task asks first, then deletes the Task and closes`() {
        val editor = SpyChecklistItemEditorService()
        val closes = makeSUT(editor = editor, editing = storedChecklistItem)

        composeRule.onNodeWithText("Delete task").performScrollTo().performClick()

        composeRule.onNodeWithText("Delete this task?").assertIsDisplayed()
        composeRule.onNodeWithText("This permanently removes the task and its history. This can't be undone.").assertIsDisplayed()
        assertTrue(editor.deletedIds.isEmpty())

        composeRule.onNodeWithText("Delete").performClick()
        composeRule.waitForIdle()

        assertEquals(listOf(storedChecklistItem.id), editor.deletedIds)
        assertEquals(1, closes.count)
    }

    @Test
    fun `Cancel in the delete dialog changes nothing`() {
        val editor = SpyChecklistItemEditorService()
        val closes = makeSUT(editor = editor, editing = storedChecklistItem)

        composeRule.onNodeWithText("Delete task").performScrollTo().performClick()
        composeRule.onNodeWithText("Cancel").performClick()

        composeRule.onNodeWithText("Delete this task?").assertDoesNotExist()
        assertTrue(editor.deletedIds.isEmpty())
        assertEquals(0, closes.count)
    }

    // Helpers

    private val storedChecklistItem = ChecklistItem(
        id = UUID.randomUUID(),
        title = "Read",
        details = "Ten pages",
        schedule = Schedule.Daily,
        createdAt = Instant.EPOCH,
    )

    private fun setDeviceTimeFormat(hours: String) {
        Settings.System.putString(RuntimeEnvironment.getApplication().contentResolver, Settings.System.TIME_12_24, hours)
    }

    private class SpyClose {
        var count = 0
    }

    private fun makeSUT(editor: ChecklistItemEditorService, editing: ChecklistItem? = null): SpyClose {
        val closes = SpyClose()
        val sut = ChecklistItemViewModel(
            mode = editing?.let { ChecklistItemViewModel.Mode.Edit(it.id) } ?: ChecklistItemViewModel.Mode.Create,
            detailService = StubChecklistItemDetailService(editing),
            editorService = editor,
            clock = Clock.fixed(day(0).atTime(12, 0).toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
            zone = ZoneOffset.UTC,
        )
        composeRule.setContent {
            DailyQuestTheme { ChecklistItemScreen(checklistItemId = editing?.id, onClose = { closes.count++ }, viewModel = sut) }
        }
        return closes
    }

    /** Nested: the ViewModel suite in this package has its own top-level spy. */
    private class SpyChecklistItemEditorService : ChecklistItemEditorService {
        val created = mutableListOf<ChecklistItemDraft>()
        val updated = mutableListOf<ChecklistItem>()
        val archivedIds = mutableListOf<UUID>()
        val deletedIds = mutableListOf<UUID>()

        override suspend fun create(draft: ChecklistItemDraft): ChecklistItem {
            created += draft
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

    private class StubChecklistItemDetailService(private val checklistItem: ChecklistItem?) : ChecklistItemDetailService {
        override suspend fun checklistItem(id: UUID): ChecklistItem? = checklistItem?.takeIf { it.id == id }
    }
}
