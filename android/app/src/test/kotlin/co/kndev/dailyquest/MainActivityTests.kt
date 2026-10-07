package co.kndev.dailyquest

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class MainActivityTests {
    @get:Rule
    val composeRule = createAndroidComposeRule<MainActivity>()

    @Test
    fun `launching shows Today with its empty state`() {
        composeRule.onNodeWithText("Today").assertIsDisplayed()
        composeRule.onNodeWithText("No tasks yet").assertIsDisplayed()
        composeRule.onNodeWithText("Add a task to start a streak.").assertIsDisplayed()
    }
}
