package co.kndev.dailyquest.today.presentation

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.util.UUID
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class TodayScreenTests {
    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun `tapping the control toggles the row`() {
        val service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate"))
        val viewModel = TodayViewModel(service)
        composeRule.setContent { DailyQuestTheme { TodayScreen(viewModel = viewModel) } }

        composeRule.onNodeWithText("Meditate").performClick()

        composeRule.onNodeWithText("Meditate").assertIsOn().assert(hasStateDescription("completed"))

        composeRule.onNodeWithText("Meditate").performClick()

        composeRule.onNodeWithText("Meditate").assertIsOff().assert(hasStateDescription("not completed"))
    }

    private fun hasStateDescription(state: String) = SemanticsMatcher.expectValue(SemanticsProperties.StateDescription, state)
}

/** Stands in for the database: a toggle flips the stored Task and pushes it back. */
private class FakeTodayService(checklistItem: TodayChecklistItem) : TodayService {
    private val snapshots = MutableStateFlow(TodaySnapshot(dueToday = listOf(checklistItem), notScheduledToday = emptyList()))

    override fun todaysSnapshot() = snapshots

    override suspend fun toggleCompletion(checklistItemId: UUID) {
        snapshots.value = snapshots.value.copy(
            dueToday = snapshots.value.dueToday.map {
                if (it.id == checklistItemId) it.copy(isCompletedToday = !it.isCompletedToday) else it
            },
        )
    }
}
