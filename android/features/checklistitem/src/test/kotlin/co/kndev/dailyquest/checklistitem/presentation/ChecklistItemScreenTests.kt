package co.kndev.dailyquest.checklistitem.presentation

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import java.time.Instant
import java.util.UUID
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

// Added: iOS has no UI test to port; the issue asks for the validation error, closing and the save return.
@RunWith(RobolectricTestRunner::class)
class ChecklistItemScreenTests {
    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun `saving an empty title shows the error and saves nothing`() {
        val editor = SpyChecklistItemEditorService()
        val closes = makeSUT(editor = editor)

        composeRule.onNodeWithText("Give the task a title.").assertDoesNotExist()

        composeRule.onNodeWithText("Save").performClick()

        composeRule.onNodeWithText("Give the task a title.").assertIsDisplayed()
        assertTrue(editor.created.isEmpty())
        assertEquals(0, closes.count)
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

    // Helpers

    private class CloseCounter {
        var count = 0
    }

    private fun makeSUT(editor: ChecklistItemEditorService): CloseCounter {
        val closes = CloseCounter()
        val sut = ChecklistItemViewModel(editorService = editor)
        composeRule.setContent {
            DailyQuestTheme { ChecklistItemScreen(onClose = { closes.count++ }, viewModel = sut) }
        }
        return closes
    }

    /** Nested: the ViewModel suite in this package has its own top-level spy. */
    private class SpyChecklistItemEditorService : ChecklistItemEditorService {
        val created = mutableListOf<ChecklistItemDraft>()

        override suspend fun create(draft: ChecklistItemDraft): ChecklistItem {
            created += draft
            return ChecklistItem(id = UUID.randomUUID(), title = draft.title, schedule = draft.schedule, createdAt = Instant.EPOCH)
        }
    }
}
