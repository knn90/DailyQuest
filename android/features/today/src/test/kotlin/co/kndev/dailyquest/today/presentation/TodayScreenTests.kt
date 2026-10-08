package co.kndev.dailyquest.today.presentation

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import java.util.UUID
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** iOS has no view test to port for the Not scheduled today section; these cover what its view owns. */
@RunWith(RobolectricTestRunner::class)
class TodayScreenTests {
    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun `off-schedule tasks are listed with their weekday summary`() {
        makeSUT(due = emptyList(), off = listOf(makeOffScheduleChecklistItem(title = "Gym")))

        composeRule.onNodeWithText(TodayCopy.notScheduledTitle).assertIsDisplayed()
        composeRule.onNodeWithText("Gym").assertIsDisplayed()
        composeRule.onNodeWithText("Mon, Thu").assertIsDisplayed()
    }

    @Test
    fun `the section collapses and expands`() {
        makeSUT(due = listOf(makeChecklistItem()), off = listOf(makeOffScheduleChecklistItem(title = "Gym")))

        composeRule.onNodeWithText("Gym").assertDoesNotExist()

        composeRule.onNodeWithText(TodayCopy.notScheduledTitle).performClick()

        composeRule.onNodeWithText("Gym").assertIsDisplayed()

        composeRule.onNodeWithText(TodayCopy.notScheduledTitle).performClick()

        composeRule.onNodeWithText("Gym").assertDoesNotExist()
    }

    @Test
    fun `the section is hidden when nothing is off-schedule`() {
        makeSUT(due = listOf(makeChecklistItem()), off = emptyList())

        composeRule.onNodeWithText(TodayCopy.notScheduledTitle).assertDoesNotExist()
    }

    // Helpers

    private fun makeSUT(due: List<TodayChecklistItem>, off: List<OffScheduleChecklistItem>) {
        composeRule.setContent {
            DailyQuestTheme {
                TodayContent(uiState = TodayUiState(dueToday = due, notScheduledToday = off))
            }
        }
    }

    private fun makeChecklistItem() = TodayChecklistItem(id = UUID.randomUUID(), title = "Read")

    private fun makeOffScheduleChecklistItem(title: String) = OffScheduleChecklistItem(
        id = UUID.randomUUID(),
        title = title,
        schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.THURSDAY)),
    )
}
