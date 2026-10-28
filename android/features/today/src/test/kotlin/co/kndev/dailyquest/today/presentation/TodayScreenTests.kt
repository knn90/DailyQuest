package co.kndev.dailyquest.today.presentation

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performCustomAccessibilityActionWithLabel
import androidx.compose.ui.test.performTouchInput
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.time.LocalDate
import java.util.UUID
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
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
        makeSUT(service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate")))

        composeRule.onNodeWithText("Meditate").performClick()

        composeRule.onNodeWithText("Meditate").assertIsOn().assert(hasStateDescription("completed"))

        composeRule.onNodeWithText("Meditate").performClick()

        composeRule.onNodeWithText("Meditate").assertIsOff().assert(hasStateDescription("not completed"))
    }

    @Test
    fun `a running Streak badge reads its count`() {
        makeSUT(service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate", currentStreak = 3)))

        composeRule.onNodeWithContentDescription("streak 3").assertExists()
    }

    @Test
    fun `a zero Streak badge reads nothing`() {
        makeSUT(service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate", currentStreak = 0)))

        composeRule.onNodeWithContentDescription("streak", substring = true).assertDoesNotExist()
    }

    // Added: iOS has no UI test to port; the issue asks that "Add task" opens the Task screen.
    @Test
    fun `tapping Add task asks to open the Task screen`() {
        var adds = 0
        makeSUT(service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate")), onAddChecklistItem = { adds++ })

        composeRule.onNodeWithText("Add task").performClick()

        assertEquals(1, adds)
    }

    // Added: iOS has no UI test to port; the issue asks that the right of a row, and an off-schedule row, open the Task.
    @Test
    fun `tapping the right of a row asks to open its Task, leaving its Completion alone`() {
        val id = UUID.randomUUID()
        val selected = mutableListOf<UUID>()
        makeSUT(
            service = FakeTodayService(TodayChecklistItem(id = id, title = "Meditate", currentStreak = 3)),
            onSelectChecklistItem = { selected += it },
        )

        composeRule.onNodeWithContentDescription("Edit Meditate").performClick()

        assertEquals(listOf(id), selected)
        composeRule.onNodeWithText("Meditate").assertIsOff()
    }

    @Test
    fun `tapping a Not scheduled today row asks to open its Task`() {
        val id = UUID.randomUUID()
        val selected = mutableListOf<UUID>()
        val gym = OffScheduleChecklistItem(id = id, title = "Gym", schedule = Schedule.Weekdays(setOf(Weekday.TUESDAY)))
        makeSUT(service = FakeTodayService(offSchedule = listOf(gym)), onSelectChecklistItem = { selected += it })

        composeRule.onNodeWithContentDescription("Edit Gym").performClick()

        assertEquals(listOf(id), selected)
    }

    // Row menu
    //
    // Added: iOS has no UI test to port; the issue asks that a long-press on a Due row shows Archive and Delete.

    @Test
    fun `long-pressing a Due row shows Archive and Delete`() {
        makeSUT(service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate")))

        composeRule.onNodeWithText("Meditate").performTouchInput { longClick() }

        composeRule.onNodeWithText("Archive").assertIsDisplayed()
        composeRule.onNodeWithText("Delete").assertIsDisplayed()
    }

    @Test
    fun `long-pressing a Due row leaves its Completion alone`() {
        makeSUT(service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate")))

        composeRule.onNodeWithText("Meditate").performTouchInput { longClick() }

        composeRule.onNodeWithText("Meditate").assertIsOff()
    }

    @Test
    fun `Archive in the row menu archives the Task without asking`() {
        val id = UUID.randomUUID()
        val service = FakeTodayService(TodayChecklistItem(id = id, title = "Meditate"))
        makeSUT(service = service)

        composeRule.onNodeWithText("Meditate").performTouchInput { longClick() }
        composeRule.onNodeWithText("Archive").performClick()

        assertEquals(listOf(id), service.archivedIds)
        composeRule.onNodeWithText("Delete this task?").assertDoesNotExist()
    }

    @Test
    fun `Delete in the row menu asks first, then deletes the Task`() {
        val id = UUID.randomUUID()
        val service = FakeTodayService(TodayChecklistItem(id = id, title = "Meditate"))
        makeSUT(service = service)

        composeRule.onNodeWithText("Meditate").performTouchInput { longClick() }
        composeRule.onNodeWithText("Delete").performClick()

        composeRule.onNodeWithText("Delete this task?").assertIsDisplayed()
        composeRule.onNodeWithText("This permanently removes the task and its history. This can't be undone.").assertIsDisplayed()
        assertTrue(service.deletedIds.isEmpty())

        composeRule.onNodeWithText("Delete").performClick()

        assertEquals(listOf(id), service.deletedIds)
    }

    @Test
    fun `cancelling the delete dialog keeps the Task`() {
        val service = FakeTodayService(TodayChecklistItem(id = UUID.randomUUID(), title = "Meditate"))
        makeSUT(service = service)

        composeRule.onNodeWithText("Meditate").performTouchInput { longClick() }
        composeRule.onNodeWithText("Delete").performClick()
        composeRule.onNodeWithText("Cancel").performClick()

        composeRule.onNodeWithText("Delete this task?").assertDoesNotExist()
        assertTrue(service.deletedIds.isEmpty())
    }

    @Test
    fun `a Not scheduled today row has no menu`() {
        val gym = OffScheduleChecklistItem(id = UUID.randomUUID(), title = "Gym", schedule = Schedule.Weekdays(setOf(Weekday.TUESDAY)))
        makeSUT(service = FakeTodayService(offSchedule = listOf(gym)))

        composeRule.onNodeWithContentDescription("Edit Gym").performTouchInput { longClick() }

        composeRule.onNodeWithText("Archive").assertDoesNotExist()
    }

    // TalkBack lists a row's custom actions, so Archive and Delete need no long-press gesture.
    @OptIn(ExperimentalTestApi::class)
    @Test
    fun `a Due row offers Archive and Delete to TalkBack`() {
        val id = UUID.randomUUID()
        val service = FakeTodayService(TodayChecklistItem(id = id, title = "Meditate"))
        makeSUT(service = service)

        composeRule.onNodeWithText("Meditate").performCustomAccessibilityActionWithLabel("Archive")

        assertEquals(listOf(id), service.archivedIds)

        composeRule.onNodeWithContentDescription("Edit Meditate").performCustomAccessibilityActionWithLabel("Delete")

        composeRule.onNodeWithText("Delete this task?").assertIsDisplayed()
    }

    // Helpers

    private fun makeSUT(
        service: TodayService,
        onAddChecklistItem: () -> Unit = {},
        onSelectChecklistItem: (UUID) -> Unit = {},
    ) {
        val sut = TodayViewModel(service = service)
        composeRule.setContent {
            DailyQuestTheme {
                TodayScreen(
                    onAddChecklistItem = onAddChecklistItem,
                    onSelectChecklistItem = onSelectChecklistItem,
                    viewModel = sut,
                )
            }
        }
    }

    private fun hasStateDescription(state: String) = SemanticsMatcher.expectValue(SemanticsProperties.StateDescription, state)
}

/** Stands in for the database: a toggle flips the stored Task and pushes it back. Records each archive and delete. */
private class FakeTodayService(
    vararg dueToday: TodayChecklistItem,
    offSchedule: List<OffScheduleChecklistItem> = emptyList(),
) : TodayService {
    private val snapshots = MutableStateFlow(
        TodaySnapshot(day = LocalDate.of(2024, 1, 1), dueToday = dueToday.toList(), notScheduledToday = offSchedule),
    )

    override fun todaysSnapshot() = snapshots

    override suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate) {
        snapshots.value = snapshots.value.copy(
            dueToday = snapshots.value.dueToday.map {
                if (it.id == checklistItemId) it.copy(isCompletedToday = !it.isCompletedToday) else it
            },
        )
    }
    val archivedIds = mutableListOf<UUID>()
    val deletedIds = mutableListOf<UUID>()

    override suspend fun archive(checklistItemId: UUID) {
        archivedIds += checklistItemId
    }

    override suspend fun delete(checklistItemId: UUID) {
        deletedIds += checklistItemId
    }
}
