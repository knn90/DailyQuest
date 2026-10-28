package co.kndev.dailyquest.today.presentation

import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.time.LocalDate
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class TodayViewModelTests {
    @Before
    fun setUp() {
        Dispatchers.setMain(UnconfinedTestDispatcher())
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    // load

    @Test
    fun `load() populates tasks from the service`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem(title = "Read"))
        val sut = makeSUT(service = spy)

        val uiState = sut.uiState.value

        assertEquals(listOf("Read"), uiState.dueToday.map { it.title })
        assertEquals(1, spy.observerCount)
    }

    @Test
    fun `load() replaces previously loaded tasks`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem(title = "A"), makeChecklistItem(title = "B"))
        val sut = makeSUT(service = spy)

        spy.nextChecklistItems = listOf(makeChecklistItem(title = "C"))

        assertEquals(listOf("C"), sut.uiState.value.dueToday.map { it.title })
    }

    @Test
    fun `load() populates both the due and not-scheduled-today lists`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem(title = "Due"))
        spy.nextOffSchedule = listOf(makeOffScheduleChecklistItem(title = "Off"))
        val sut = makeSUT(service = spy)

        val uiState = sut.uiState.value

        assertEquals(listOf("Due"), uiState.dueToday.map { it.title })
        assertEquals(listOf("Off"), uiState.notScheduledToday.map { it.title })
    }

    // Moved: "crossing midnight moves Today to the new day" is in LocalTodayServiceTests. The day reaches the service
    // on a stream, so this ViewModel has no reload to test.

    // toggle
    //
    // Dropped: "toggle() flips isCompletedToday optimistically before the service returns". Today observes the
    // database, so there is no optimistic flip; the new state is pushed, as "toggling a task moves it between marked
    // and unmarked" checks.

    // Adapted: there is no post-toggle read, so the spy pushes the stored state the database would, and the case
    // checks that state, Streak included, reaches the UI.
    @Test
    fun `toggle() reconciles with the service's post-toggle state`() {
        val id = UUID.randomUUID()
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem(id = id, isCompletedToday = false, currentStreak = 0))
        // The stored Streak (7) is something the toggle alone cannot predict.
        spy.toggleHook = {
            spy.nextChecklistItems = listOf(makeChecklistItem(id = id, isCompletedToday = true, currentStreak = 7))
        }
        val sut = makeSUT(service = spy)

        sut.toggle(checklistItemId = id)

        assertTrue(sut.uiState.value.dueToday.first().isCompletedToday)
        assertEquals(7, sut.uiState.value.dueToday.first().currentStreak)
        assertEquals(listOf(id), spy.toggledIds)
    }

    // Added: iOS's service works out the day itself; here a Completion goes on the day Today shows.
    @Test
    fun `toggle() completes the task on the day Today shows`() {
        val id = UUID.randomUUID()
        val spy = SpyTodayService()
        spy.day = LocalDate.of(2024, 1, 5)
        spy.nextChecklistItems = listOf(makeChecklistItem(id = id))
        val sut = makeSUT(service = spy)

        sut.toggle(checklistItemId = id)

        assertEquals(listOf(LocalDate.of(2024, 1, 5)), spy.toggledDays)
    }

    @Test
    fun `toggle() of an id not in the due list persists nothing`() {
        val spy = SpyTodayService()
        val sut = makeSUT(service = spy)
        val id = UUID.randomUUID()

        sut.toggle(checklistItemId = id)

        assertTrue(spy.toggledIds.isEmpty())
        assertTrue(sut.uiState.value.dueToday.isEmpty())
    }

    // Adapted: no load count to assert, as there is no post-toggle read to skip.
    @Test
    fun `toggle() of an off-schedule id persists nothing`() {
        val id = UUID.randomUUID()
        val spy = SpyTodayService()
        spy.nextOffSchedule = listOf(makeOffScheduleChecklistItem(id = id))
        val sut = makeSUT(service = spy)

        sut.toggle(checklistItemId = id)

        assertTrue(spy.toggledIds.isEmpty())
    }

    // missed-yesterday nudge

    @Test
    fun `nudge is shown when any task was missed yesterday`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(
            makeChecklistItem(title = "A", missedYesterday = false),
            makeChecklistItem(title = "B", missedYesterday = true),
        )
        val sut = makeSUT(service = spy)

        val uiState = sut.uiState.value

        assertTrue(uiState.showsMissedYesterdayNudge)
    }

    @Test
    fun `nudge is hidden when no task was missed yesterday`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem(missedYesterday = false))
        val sut = makeSUT(service = spy)

        val uiState = sut.uiState.value

        assertFalse(uiState.showsMissedYesterdayNudge)
    }

    // Adapted: the reload is the database pushing the new list.
    @Test
    fun `nudge disappears after a reload returns no missed tasks`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem(missedYesterday = true))
        val sut = makeSUT(service = spy)

        assertTrue(sut.uiState.value.showsMissedYesterdayNudge)

        spy.nextChecklistItems = listOf(makeChecklistItem(missedYesterday = false))

        assertFalse(sut.uiState.value.showsMissedYesterdayNudge)
    }

    // empty-state matrix (Kotlin names can't hold ":", so Swift's ": " reads " - ")

    @Test
    fun `no tasks at all - full empty state, no inline line, section hidden`() {
        val sut = loaded(due = emptyList(), off = emptyList())

        val uiState = sut.uiState.value

        assertTrue(uiState.showsFullEmptyState)
        assertFalse(uiState.showsNothingDueLine)
        assertFalse(uiState.showsOffScheduleSection)
    }

    @Test
    fun `nothing due but off-schedule exist - inline line, section shown and starts expanded`() {
        val sut = loaded(due = emptyList(), off = listOf(makeOffScheduleChecklistItem()))

        val uiState = sut.uiState.value

        assertFalse(uiState.showsFullEmptyState)
        assertTrue(uiState.showsNothingDueLine)
        assertTrue(uiState.showsOffScheduleSection)
        assertTrue(uiState.offScheduleStartsExpanded)
    }

    @Test
    fun `tasks due, none off-schedule - list only, section hidden`() {
        val sut = loaded(due = listOf(makeChecklistItem()), off = emptyList())

        val uiState = sut.uiState.value

        assertFalse(uiState.showsFullEmptyState)
        assertFalse(uiState.showsNothingDueLine)
        assertFalse(uiState.showsOffScheduleSection)
    }

    @Test
    fun `tasks due and off-schedule exist - section shown and starts collapsed`() {
        val sut = loaded(due = listOf(makeChecklistItem()), off = listOf(makeOffScheduleChecklistItem()))

        val uiState = sut.uiState.value

        assertFalse(uiState.showsFullEmptyState)
        assertFalse(uiState.showsNothingDueLine)
        assertTrue(uiState.showsOffScheduleSection)
        assertFalse(uiState.offScheduleStartsExpanded)
    }

    @Test
    fun `derived expansion flips when the last due task is edited off today`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem())
        spy.nextOffSchedule = listOf(makeOffScheduleChecklistItem())
        val sut = makeSUT(service = spy)

        assertFalse(sut.uiState.value.offScheduleStartsExpanded)

        spy.nextChecklistItems = emptyList()

        assertTrue(sut.uiState.value.offScheduleStartsExpanded)
    }

    // Day progress

    @Test
    fun `markedCount and dueCount count only the tasks due today`() {
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(
            makeChecklistItem(title = "Done", isCompletedToday = true),
            makeChecklistItem(title = "Todo", isCompletedToday = false),
            makeChecklistItem(title = "Also todo", isCompletedToday = false),
        )
        // Off-schedule tasks share the screen but are not in play today, so neither count sees them.
        spy.nextOffSchedule = listOf(makeOffScheduleChecklistItem(title = "Off"))
        val sut = makeSUT(service = spy)

        val uiState = sut.uiState.value

        assertEquals(1, uiState.markedCount)
        assertEquals(3, uiState.dueCount)
    }

    // Adapted: there is no load() to wait for, so "before a load" is the state before the first push.
    @Test
    fun `progress counts are zero before a load and when nothing is due`() {
        val before = TodayUiState()

        val sut = makeSUT(service = SpyTodayService())

        assertEquals(0, before.markedCount)
        assertEquals(0, before.dueCount)
        assertEquals(0, sut.uiState.value.markedCount)
        assertEquals(0, sut.uiState.value.dueCount)
    }

    @Test
    fun `toggling a task moves it between marked and unmarked`() {
        val id = UUID.randomUUID()
        val other = makeChecklistItem()
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(makeChecklistItem(id = id, isCompletedToday = false), other)
        // The spy doesn't persist, so stand in for the database: a toggle pushes the Task marked.
        spy.toggleHook = { spy.nextChecklistItems = listOf(makeChecklistItem(id = id, isCompletedToday = true), other) }
        val sut = makeSUT(service = spy)

        assertEquals(0, sut.uiState.value.markedCount)

        sut.toggle(checklistItemId = id)

        assertEquals(1, sut.uiState.value.markedCount)
        assertEquals(2, sut.uiState.value.dueCount)
        assertEquals(listOf(id), spy.toggledIds)
    }

    // archive and delete
    //
    // Added: iOS has no archive or delete cases in this suite; its Today hands both to the app. Here the ViewModel
    // forwards them to its service, Due tasks only, as only Due rows have the menu.

    @Test
    fun `archive() archives the task through the service`() {
        val checklistItem = makeChecklistItem()
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(checklistItem)
        val sut = makeSUT(service = spy)

        sut.archive(checklistItemId = checklistItem.id)

        assertEquals(listOf(checklistItem.id), spy.archivedIds)
    }

    @Test
    fun `archive() of an off-schedule id persists nothing`() {
        val off = makeOffScheduleChecklistItem()
        val spy = SpyTodayService()
        spy.nextOffSchedule = listOf(off)
        val sut = makeSUT(service = spy)

        sut.archive(checklistItemId = off.id)

        assertTrue(spy.archivedIds.isEmpty())
    }

    @Test
    fun `delete() deletes the task through the service`() {
        val checklistItem = makeChecklistItem()
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(checklistItem)
        val sut = makeSUT(service = spy)

        sut.delete(checklistItemId = checklistItem.id)

        assertEquals(listOf(checklistItem.id), spy.deletedIds)
    }

    @Test
    fun `delete() of an off-schedule id persists nothing`() {
        val off = makeOffScheduleChecklistItem()
        val spy = SpyTodayService()
        spy.nextOffSchedule = listOf(off)
        val sut = makeSUT(service = spy)

        sut.delete(checklistItemId = off.id)

        assertTrue(spy.deletedIds.isEmpty())
    }

    // As iOS's app ignores a failed archive or delete: Today keeps showing what is stored.
    @Test
    fun `a failed archive or delete leaves Today as it was`() = runTest {
        val checklistItem = makeChecklistItem()
        val spy = SpyTodayService()
        spy.nextChecklistItems = listOf(checklistItem)
        spy.writeError = IllegalStateException("not found")
        val sut = makeSUT(service = spy)

        sut.archive(checklistItemId = checklistItem.id)
        sut.delete(checklistItemId = checklistItem.id)

        assertEquals(listOf(checklistItem), sut.uiState.value.dueToday)
    }

    // Helpers

    private fun makeSUT(service: TodayService) = TodayViewModel(service = service)

    private fun loaded(due: List<TodayChecklistItem>, off: List<OffScheduleChecklistItem>): TodayViewModel {
        val spy = SpyTodayService()
        spy.nextChecklistItems = due
        spy.nextOffSchedule = off
        return makeSUT(service = spy)
    }

    private fun makeChecklistItem(
        id: UUID = UUID.randomUUID(),
        title: String = "Task",
        isCompletedToday: Boolean = false,
        currentStreak: Int = 0,
        missedYesterday: Boolean = false,
    ) = TodayChecklistItem(
        id = id,
        title = title,
        isCompletedToday = isCompletedToday,
        currentStreak = currentStreak,
        missedYesterday = missedYesterday,
    )

    private fun makeOffScheduleChecklistItem(id: UUID = UUID.randomUUID(), title: String = "Off-schedule") =
        OffScheduleChecklistItem(id = id, title = title, schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)))
}

/** Stands in for the database: setting a list pushes a new snapshot to whoever observes. Records each write. */
private class SpyTodayService : TodayService {
    private val snapshots = MutableStateFlow(
        TodaySnapshot(day = LocalDate.of(2024, 1, 1), dueToday = emptyList(), notScheduledToday = emptyList()),
    )

    var nextChecklistItems: List<TodayChecklistItem>
        get() = snapshots.value.dueToday
        set(value) {
            snapshots.value = snapshots.value.copy(dueToday = value)
        }

    var nextOffSchedule: List<OffScheduleChecklistItem>
        get() = snapshots.value.notScheduledToday
        set(value) {
            snapshots.value = snapshots.value.copy(notScheduledToday = value)
        }

    var day: LocalDate
        get() = snapshots.value.day
        set(value) {
            snapshots.value = snapshots.value.copy(day = value)
        }

    var toggleHook: (() -> Unit)? = null
    val toggledIds = mutableListOf<UUID>()
    val toggledDays = mutableListOf<LocalDate>()

    val observerCount: Int get() = snapshots.subscriptionCount.value

    override fun todaysSnapshot() = snapshots

    override suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate) {
        toggledIds += checklistItemId
        toggledDays += day
        toggleHook?.invoke()
    }

    var writeError: Exception? = null
    val archivedIds = mutableListOf<UUID>()
    val deletedIds = mutableListOf<UUID>()

    override suspend fun archive(checklistItemId: UUID) {
        writeError?.let { throw it }
        archivedIds += checklistItemId
    }

    override suspend fun delete(checklistItemId: UUID) {
        writeError?.let { throw it }
        deletedIds += checklistItemId
    }
}
