package co.kndev.dailyquest

import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasText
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

    @OptIn(ExperimentalTestApi::class)
    @Test
    fun `launching a debug build shows Today with the seeded Meditate`() {
        composeRule.waitUntilExactlyOneExists(hasText("Meditate"), timeoutMillis = 5_000)

        composeRule.onNodeWithText("Today").assertIsDisplayed()
        composeRule.onNodeWithText("Meditate").assertIsDisplayed()
        composeRule.onNodeWithText("Ten quiet minutes before the day starts").assertIsDisplayed()
    }
}
