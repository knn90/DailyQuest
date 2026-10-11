package co.kndev.dailyquest

import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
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

        composeRule.onNodeWithText("Today").assertIsDisplayed()
        composeRule.onNodeWithText("Read").assertDoesNotExist()
        openTaskScreen()
        composeRule.onNodeWithText("Read").assertDoesNotExist()
    }

    @Test
    fun `back discards the draft without asking`() {
        openTaskScreen()
        composeRule.onNodeWithText("Title").performTextInput("Read")

        composeRule.runOnUiThread { composeRule.activity.onBackPressedDispatcher.onBackPressed() }

        composeRule.onNodeWithText("Today").assertIsDisplayed()
        composeRule.onNodeWithText("Read").assertDoesNotExist()
        openTaskScreen()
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

    // Helpers

    private fun openTaskScreen() {
        composeRule.waitUntilExactlyOneExists(hasText("Add task"), timeoutMillis = 5_000)
        composeRule.onNodeWithText("Add task").performClick()
        composeRule.waitUntilExactlyOneExists(hasText("New Task"), timeoutMillis = 5_000)
    }
}
