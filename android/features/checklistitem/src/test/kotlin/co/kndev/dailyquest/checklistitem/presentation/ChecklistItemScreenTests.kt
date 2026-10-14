package co.kndev.dailyquest.checklistitem.presentation

import android.provider.Settings
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.LifecycleRegistry
import androidx.lifecycle.compose.LocalLifecycleOwner
import co.kndev.dailyquest.checklistitem.day
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.ChecklistItem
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
// weekday buttons' TalkBack labels, and the Cue time row in the device's 12 or 24 hour format.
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
    fun `the Cue time row follows a change to the device's 12 or 24 hour format when the screen resumes`() {
        setDeviceTimeFormat("12")
        val lifecycle = StubLifecycleOwner()
        makeSUT(editor = SpyChecklistItemEditorService(), lifecycleOwner = lifecycle)
        composeRule.onNodeWithText("Remind me").performScrollTo().performClick()
        composeRule.onNodeWithText("AM", substring = true).performScrollTo().assertIsDisplayed()

        lifecycle.registry.currentState = Lifecycle.State.CREATED
        composeRule.waitForIdle()
        setDeviceTimeFormat("24")
        lifecycle.registry.currentState = Lifecycle.State.RESUMED
        composeRule.waitForIdle()

        composeRule.onNodeWithText("09:00", substring = true).performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("AM", substring = true).assertDoesNotExist()
    }

    @Test
    fun `the Cue time row opens the time picker`() {
        makeSUT(editor = SpyChecklistItemEditorService())
        composeRule.onNodeWithText("Remind me").performScrollTo().performClick()

        composeRule.onNodeWithText("9:00", substring = true).performScrollTo().performClick()

        composeRule.onNodeWithText("OK").assertIsDisplayed()

        composeRule.onNodeWithText("OK").performClick()

        composeRule.onNodeWithText("OK").assertDoesNotExist()
    }

    // Helpers

    private fun setDeviceTimeFormat(hours: String) {
        Settings.System.putString(RuntimeEnvironment.getApplication().contentResolver, Settings.System.TIME_12_24, hours)
    }

    private class StubLifecycleOwner : LifecycleOwner {
        val registry = LifecycleRegistry(this).apply { currentState = Lifecycle.State.RESUMED }
        override val lifecycle: Lifecycle get() = registry
    }

    private class SpyClose {
        var count = 0
    }

    private fun makeSUT(editor: ChecklistItemEditorService, lifecycleOwner: LifecycleOwner? = null): SpyClose {
        val closes = SpyClose()
        val sut = ChecklistItemViewModel(
            editorService = editor,
            clock = Clock.fixed(day(0).atTime(12, 0).toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
            zone = ZoneOffset.UTC,
        )
        composeRule.setContent {
            CompositionLocalProvider(LocalLifecycleOwner provides (lifecycleOwner ?: LocalLifecycleOwner.current)) {
                DailyQuestTheme { ChecklistItemScreen(onClose = { closes.count++ }, viewModel = sut) }
            }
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

        override suspend fun update(checklistItem: ChecklistItem) = Unit
    }
}
