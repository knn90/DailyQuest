package co.kndev.dailyquest.today.presentation

import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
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

    // Helpers

    private fun makeSUT(service: TodayService) = TodayViewModel(service = service)

    private fun loaded(due: List<TodayChecklistItem>, off: List<OffScheduleChecklistItem>): TodayViewModel {
        val spy = SpyTodayService()
        spy.nextChecklistItems = due
        spy.nextOffSchedule = off
        return makeSUT(service = spy)
    }

    private fun makeChecklistItem(id: UUID = UUID.randomUUID(), title: String = "Task") =
        TodayChecklistItem(id = id, title = title)

    private fun makeOffScheduleChecklistItem(id: UUID = UUID.randomUUID(), title: String = "Off-schedule") =
        OffScheduleChecklistItem(id = id, title = title, schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)))
}

/** Stands in for the database: setting a list pushes a new snapshot to whoever observes. */
private class SpyTodayService : TodayService {
    private val snapshots = MutableStateFlow(TodaySnapshot(dueToday = emptyList(), notScheduledToday = emptyList()))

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

    val observerCount: Int get() = snapshots.subscriptionCount.value

    override fun todaysSnapshot() = snapshots

    override suspend fun toggleCompletion(checklistItemId: UUID) {}
}
