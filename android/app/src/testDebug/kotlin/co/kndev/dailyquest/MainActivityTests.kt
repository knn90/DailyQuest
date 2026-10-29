package co.kndev.dailyquest

import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTextReplacement
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@OptIn(ExperimentalTestApi::class)
@RunWith(RobolectricTestRunner::class)
class MainActivityTests {
    @get:Rule
    val composeRule = createAndroidComposeRule<MainActivity>()

    @Test
    fun `launching a debug build shows Today with the seeded Meditate`() {
        composeRule.waitUntilExactlyOneExists(hasText("Meditate"), timeoutMillis = 5_000)

        composeRule.onNodeWithText("Today").assertIsDisplayed()
        composeRule.onNodeWithText("Meditate").assertIsDisplayed()
        composeRule.onNodeWithText("Ten quiet minutes before the day starts").assertIsDisplayed()
    }

    // The Task screen
    //
    // Added: iOS has no UI test to port; the issue asks for the Task screen's navigation, discard and rotation.

    @Test
    fun `Add task opens the Task screen`() {
        openTaskScreen()

        composeRule.onNodeWithText("New Task").assertIsDisplayed()
    }

    @Test
    fun `saving a titled Task returns to Today, where it appears`() {
        openTaskScreen()

        composeRule.onNodeWithText("Title").performTextInput("Read")
        composeRule.onNodeWithText("Save").performClick()

        composeRule.waitUntilExactlyOneExists(hasText("Read"), timeoutMillis = 5_000)
        composeRule.onNodeWithText("Today").assertIsDisplayed()
        composeRule.onNodeWithText("New Task").assertDoesNotExist()
    }

    @Test
    fun `closing discards the draft without asking`() {
        openTaskScreen()
        composeRule.onNodeWithText("Title").performTextInput("Read")

        composeRule.onNodeWithContentDescription("Cancel").performClick()
        openTaskScreen()

        composeRule.onNodeWithText("New Task").assertIsDisplayed()
        composeRule.onNodeWithText("Read").assertDoesNotExist()
    }

    @Test
    fun `back discards the draft without asking`() {
        openTaskScreen()
        composeRule.onNodeWithText("Title").performTextInput("Read")

        composeRule.runOnUiThread { composeRule.activity.onBackPressedDispatcher.onBackPressed() }
        openTaskScreen()

        composeRule.onNodeWithText("New Task").assertIsDisplayed()
        composeRule.onNodeWithText("Read").assertDoesNotExist()
    }

    @Test
    fun `the draft survives rotation`() {
        openTaskScreen()
        composeRule.onNodeWithText("Title").performTextInput("Read")

        composeRule.activityRule.scenario.recreate()

        composeRule.onNodeWithText("New Task").assertIsDisplayed()
        composeRule.onNodeWithText("Read").assertIsDisplayed()
    }

    // Editing a Task
    //
    // Added: iOS has no UI test to port; the issue asks that the right of a row opens the Task, an edit shows on Today,
    // and Archive and Delete take the Task off Today. Each case adds its own Task: the debug seed may still be writing
    // Meditate's Completions in the background.

    @Test
    fun `tapping the right of a row opens Edit Task with the Task filled in`() {
        addTask("Read")

        openTask("Read")

        composeRule.onNodeWithText("Edit Task").assertIsDisplayed()
        composeRule.onNodeWithText("Read").assertIsDisplayed()
    }

    @Test
    fun `saving an edit returns to Today, where it shows`() {
        addTask("Read")
        openTask("Read")

        composeRule.onNodeWithText("Read").performTextReplacement("Read more")
        composeRule.onNodeWithText("Save").performClick()

        composeRule.waitUntilExactlyOneExists(hasText("Read more"), timeoutMillis = 5_000)
        composeRule.onNodeWithText("Edit Task").assertDoesNotExist()
    }

    @Test
    fun `archiving returns to Today, without the Task`() {
        addTask("Read")
        openTask("Read")

        composeRule.onNodeWithText("Archive task").performScrollTo().performClick()

        composeRule.waitUntilDoesNotExist(hasText("Edit Task"), timeoutMillis = 5_000)
        composeRule.waitUntilDoesNotExist(hasText("Read"), timeoutMillis = 5_000)
        composeRule.onNodeWithText("Today").assertIsDisplayed()
    }

    @Test
    fun `deleting, once confirmed, returns to Today, without the Task`() {
        addTask("Read")
        openTask("Read")

        composeRule.onNodeWithText("Delete task").performScrollTo().performClick()
        composeRule.onNodeWithText("Delete").performClick()

        composeRule.waitUntilDoesNotExist(hasText("Edit Task"), timeoutMillis = 5_000)
        composeRule.waitUntilDoesNotExist(hasText("Read"), timeoutMillis = 5_000)
        composeRule.onNodeWithText("Today").assertIsDisplayed()
    }

    // Helpers

    private fun addTask(title: String) {
        openTaskScreen()
        composeRule.onNodeWithText("Title").performTextInput(title)
        composeRule.onNodeWithText("Save").performClick()
        composeRule.waitUntilExactlyOneExists(hasContentDescription("Edit $title"), timeoutMillis = 5_000)
    }

    private fun openTask(title: String) {
        composeRule.onNodeWithContentDescription("Edit $title").performClick()
        composeRule.waitUntilExactlyOneExists(hasText("Edit Task"), timeoutMillis = 5_000)
        composeRule.waitUntilExactlyOneExists(hasText(title), timeoutMillis = 5_000)
    }

    private fun openTaskScreen() {
        composeRule.waitUntilExactlyOneExists(hasText("Add task"), timeoutMillis = 5_000)
        composeRule.onNodeWithText("Add task").performClick()
        composeRule.waitUntilExactlyOneExists(hasText("New Task"), timeoutMillis = 5_000)
    }
}
