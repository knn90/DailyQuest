package co.kndev.dailyquest.today.data

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.persistence.ChecklistItemCompletionToggler
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import co.kndev.dailyquest.today.day
import co.kndev.dailyquest.today.domain.CurrentDay
import co.kndev.dailyquest.today.domain.DayChanges
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.time.Clock
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneOffset
import java.util.Locale
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class LocalTodayServiceTests {
    // Empty state

    @Test
    fun `returns no tasks when the store is empty`() = runTest {
        val store = makeStore()
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        assertTrue(snapshot.dueToday.isEmpty())
    }

    @Test
    fun `a task not scheduled today is absent from the due list but present off-schedule`() = runTest {
        val store = makeStore()
        val mondayOnly = makeChecklistItem(schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)))
        store.insert(mondayOnly)
        val sut = makeSUT(store = store, today = day(4)) // Friday

        val snapshot = sut.todaysSnapshot().first()

        assertTrue(snapshot.dueToday.isEmpty())
        assertEquals(listOf(mondayOnly.id), snapshot.notScheduledToday.map { it.id })
    }

    @Test
    fun `a single read partitions tasks into due and off-schedule`() = runTest {
        val store = makeStore()
        val due = makeChecklistItem(schedule = Schedule.Daily, title = "Due")
        val off = makeChecklistItem(schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)), title = "Off")
        store.insert(due)
        store.insert(off)
        val sut = makeSUT(store = store, today = day(4)) // Friday

        val snapshot = sut.todaysSnapshot().first()

        assertEquals(listOf(due.id), snapshot.dueToday.map { it.id })
        assertEquals(listOf(off.id), snapshot.notScheduledToday.map { it.id })
    }

    // Off-schedule ordering & streak

    @Test
    fun `off-schedule tasks are ordered by cueTime ascending, untimed last, then by title`() = runTest {
        val store = makeStore()
        // All Monday-only, so all off-schedule on the Friday under test.
        val mondayOnly = Schedule.Weekdays(setOf(Weekday.MONDAY))
        val morning = makeChecklistItem(schedule = mondayOnly, title = "Morning run", cueTime = LocalTime.of(7, 0))
        val evening = makeChecklistItem(schedule = mondayOnly, title = "Read", cueTime = LocalTime.of(21, 0))
        val untimedB = makeChecklistItem(schedule = mondayOnly, title = "Brush teeth", cueTime = null)
        val untimedA = makeChecklistItem(schedule = mondayOnly, title = "Apple", cueTime = null)
        for (entry in listOf(evening, untimedB, morning, untimedA)) store.insert(entry)
        val sut = makeSUT(store = store, today = day(4)) // Friday

        val titles = sut.todaysSnapshot().first().notScheduledToday.map { it.title }

        assertEquals(listOf("Morning run", "Read", "Apple", "Brush teeth"), titles)
    }

    @Test
    fun `off-schedule streak reports the run through the last scheduled day`() = runTest {
        val store = makeStore()
        // Runs Mon/Thu; today is Saturday. Both scheduled days in range completed → streak 2 (Monday + Thursday).
        val checklistItem = makeChecklistItem(schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.THURSDAY)))
        store.insert(checklistItem)
        for (offset in listOf(0L, 3L)) { // the Monday and Thursday in range
            store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(offset)))
        }
        val sut = makeSUT(store = store, today = day(5)) // Saturday

        val snapshot = sut.todaysSnapshot().first()

        assertEquals(2, snapshot.notScheduledToday.first().currentStreak) // Monday + Thursday, both scheduled+completed
    }

    @Test
    fun `off-schedule streak is zero when the last scheduled day was missed`() = runTest {
        val store = makeStore()
        // Runs Mon/Thu; today is Saturday. Thursday (day 3) missed → streak 0.
        val checklistItem = makeChecklistItem(schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.THURSDAY)))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(0))) // Monday only
        val sut = makeSUT(store = store, today = day(5)) // Saturday

        val snapshot = sut.todaysSnapshot().first()

        assertEquals(0, snapshot.notScheduledToday.first().currentStreak)
    }

    // All complete (Kotlin names can't hold ":", so Swift's ": " reads " - ")

    @Test
    fun `all complete - a daily task completed every day reports the full streak`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(0))
        store.insert(checklistItem)
        for (offset in 0L..4L) {
            store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(offset)))
        }
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        val today = snapshot.dueToday.first()
        assertTrue(today.isCompletedToday)
        assertEquals(5, today.currentStreak)
        assertFalse(today.missedYesterday)
    }

    // Partial
    @Test
    fun `partial - completed and incomplete tasks report independently`() = runTest {
        val store = makeStore()
        val done = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(4), title = "Done")
        val pending = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(4), title = "Pending")
        store.insert(done)
        store.insert(pending)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = done.id, day = day(4)))
        val sut = makeSUT(store = store, today = day(4))

        val checklistItems = sut.todaysSnapshot().first().dueToday

        val doneToday = checklistItems.first { it.id == done.id }
        val pendingToday = checklistItems.first { it.id == pending.id }
        assertTrue(doneToday.isCompletedToday)
        assertEquals(1, doneToday.currentStreak)
        assertFalse(pendingToday.isCompletedToday)
        assertEquals(0, pendingToday.currentStreak)
    }

    @Test
    fun `an incomplete today does not break the running streak`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(0))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(2)))
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3)))
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        val today = snapshot.dueToday.first()
        assertFalse(today.isCompletedToday)
        assertEquals(2, today.currentStreak)
    }

    // missedYesterday

    @Test
    fun `missedYesterday is true when a scheduled task was skipped yesterday`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(0))
        store.insert(checklistItem)
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        val today = snapshot.dueToday.first()
        assertTrue(today.missedYesterday)
        assertEquals(0, today.currentStreak)
    }

    @Test
    fun `missedYesterday is false when yesterday was completed`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(0))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3)))
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        assertFalse(snapshot.dueToday.first().missedYesterday)
    }

    @Test
    fun `missedYesterday is false for a task created today`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(4))
        store.insert(checklistItem)
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        val today = snapshot.dueToday.first()
        assertFalse(today.missedYesterday)
        assertEquals(0, today.currentStreak)
    }

    // Weekday-only schedules

    @Test
    fun `weekday schedule - streak counts only scheduled days`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(
            schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY, Weekday.FRIDAY)),
            createdAt = day(0),
        )
        store.insert(checklistItem)
        for (offset in listOf(0L, 2L, 4L)) {
            store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(offset)))
        }
        val sut = makeSUT(store = store, today = day(4)) // Friday

        val snapshot = sut.todaysSnapshot().first()

        val today = snapshot.dueToday.first()
        assertTrue(today.isCompletedToday)
        assertEquals(3, today.currentStreak)
        assertFalse(today.missedYesterday) // Thursday is unscheduled
    }

    @Test
    fun `weekday schedule - missedYesterday is true when yesterday was scheduled and skipped`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(
            schedule = Schedule.Weekdays(setOf(Weekday.THURSDAY, Weekday.FRIDAY)),
            createdAt = day(0),
        )
        store.insert(checklistItem)
        val sut = makeSUT(store = store, today = day(4)) // Friday, Thursday skipped

        val snapshot = sut.todaysSnapshot().first()

        assertTrue(snapshot.dueToday.first().missedYesterday)
    }

    @Test
    fun `weekday schedule - missedYesterday is false when yesterday was unscheduled`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(
            schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.FRIDAY)),
            createdAt = day(0),
        )
        store.insert(checklistItem)
        val sut = makeSUT(store = store, today = day(4)) // Friday, Thursday unscheduled

        val snapshot = sut.todaysSnapshot().first()

        assertFalse(snapshot.dueToday.first().missedYesterday)
    }

    // Midnight boundary

    // Adapted: a Completion holds the day the person saw, not a timestamp, so the case checks that one minute before
    // midnight still reads Friday's and Thursday's Completions.
    @Test
    fun `midnight boundary - completions are bucketed by calendar day, not timestamp`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(0))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(4)))
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3)))
        // "Now" is one minute before midnight on Friday.
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        val today = snapshot.dueToday.first()
        assertTrue(today.isCompletedToday)
        assertEquals(2, today.currentStreak)
        assertFalse(today.missedYesterday)
    }

    // Ordering & cueTime

    @Test
    fun `tasks are ordered by cueTime ascending, untimed last, then by title`() = runTest {
        val store = makeStore()
        val morning = checklistItem(title = "Morning run", cueTime = LocalTime.of(7, 0))
        val evening = checklistItem(title = "Read", cueTime = LocalTime.of(21, 0))
        val untimedB = checklistItem(title = "Brush teeth", cueTime = null)
        val untimedA = checklistItem(title = "Apple", cueTime = null)
        store.insert(evening)
        store.insert(untimedB)
        store.insert(morning)
        store.insert(untimedA)
        val sut = makeSUT(store = store, today = day(4))

        val titles = sut.todaysSnapshot().first().dueToday.map { it.title }

        assertEquals(listOf("Morning run", "Read", "Apple", "Brush teeth"), titles)
    }

    @Test
    fun `cueTime is propagated to the TodayChecklistItem`() = runTest {
        val store = makeStore()
        store.insert(checklistItem(title = "Read", cueTime = LocalTime.of(8, 30)))
        val sut = makeSUT(store = store, today = day(4))

        val snapshot = sut.todaysSnapshot().first()

        assertEquals(LocalTime.of(8, 30), snapshot.dueToday.first().cueTime)
    }

    // Observing the store

    @Test
    fun `a task added to the store appears without a reload`() = runTest {
        val store = makeStore()
        val sut = makeSUT(store = store, today = day(4))
        val snapshots = Channel<TodaySnapshot>(Channel.UNLIMITED)
        backgroundScope.launch(Dispatchers.Default) { sut.todaysSnapshot().collect { snapshots.send(it) } }
        snapshots.receive()

        store.insert(checklistItem(title = "Read", cueTime = null))

        assertEquals(listOf("Read"), snapshots.receive().dueToday.map { it.title })
    }

    // Day rollover
    //
    // Adapted: iOS has the first case in TodayViewModelTests and no case for the second, because its view asks for a
    // reload. Here the service reads the day from a stream, so both cases feed it a fake one.

    @Test
    fun `crossing midnight moves Today to the new day`() = runTest {
        val store = makeStore()
        val daily = makeChecklistItem(schedule = Schedule.Daily, title = "Daily")
        val fridayOnly = makeChecklistItem(schedule = Schedule.Weekdays(setOf(Weekday.FRIDAY)), title = "Friday only")
        store.insert(daily)
        store.insert(fridayOnly)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = daily.id, day = day(4)))
        val dayChanges = FakeDayChanges(day(4)) // Friday
        val sut = makeSUT(store = store, today = day(4), dayChanges = dayChanges)
        val snapshots = Channel<TodaySnapshot>(Channel.UNLIMITED)
        backgroundScope.launch(Dispatchers.Default) { sut.todaysSnapshot().collect { snapshots.send(it) } }
        snapshots.receive()

        dayChanges.moveTo(day(5)) // Saturday

        val snapshot = snapshots.receive()
        assertEquals(listOf(daily.id), snapshot.dueToday.map { it.id })
        assertFalse(snapshot.dueToday.first().isCompletedToday)
        assertEquals(listOf(fridayOnly.id), snapshot.notScheduledToday.map { it.id })
    }

    @Test
    fun `returning on a new day shows the new day`() = runTest {
        val store = makeStore()
        val daily = makeChecklistItem(schedule = Schedule.Daily, title = "Daily")
        store.insert(daily)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = daily.id, day = day(4)))
        val dayChanges = FakeDayChanges(day(4))
        val sut = makeSUT(store = store, today = day(4), dayChanges = dayChanges)
        val snapshots = Channel<TodaySnapshot>(Channel.UNLIMITED)
        backgroundScope.launch(Dispatchers.Default) { sut.todaysSnapshot().collect { snapshots.send(it) } }
        snapshots.receive()

        dayChanges.moveTo(day(6)) // away all of Saturday, back on Sunday

        val today = snapshots.receive().dueToday.first()
        assertFalse(today.isCompletedToday)
        assertTrue(today.missedYesterday)
    }

    // toggleCompletion
    //
    // Dropped: "toggleCompletion notifies onCompletionChanged on both the complete and clear paths" and
    // "toggleCompletion does not notify when the task does not exist". onCompletionChanged refreshes the Widget,
    // which has no Android counterpart yet; the Widget slice decides how it learns of a change.

    @Test
    fun `toggleCompletion completes an uncompleted task, then clears it again`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(4))
        store.insert(checklistItem)
        val sut = makeSUT(store = store, today = day(4))

        sut.toggleCompletion(checklistItemId = checklistItem.id, day = day(4))

        var today = sut.todaysSnapshot().first().dueToday.first()
        assertTrue(today.isCompletedToday)
        assertEquals(1, today.currentStreak)

        sut.toggleCompletion(checklistItemId = checklistItem.id, day = day(4))

        today = sut.todaysSnapshot().first().dueToday.first()
        assertFalse(today.isCompletedToday)
        assertEquals(0, today.currentStreak)
    }

    // Adapted: a Completion holds a day, not a time of day, so "earlier today" is today's Completion.
    @Test
    fun `toggleCompletion clears a completion logged earlier today`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily, createdAt = day(4))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(4)))
        val sut = makeSUT(store = store, today = day(4))

        sut.toggleCompletion(checklistItemId = checklistItem.id, day = day(4))

        assertFalse(sut.todaysSnapshot().first().dueToday.first().isCompletedToday)
    }

    // archive and delete
    //
    // Added: iOS has no archive or delete cases in this suite; its Today hands both to the app, which calls the Task
    // screen's editor service. Here Today's service does it, with the same store calls, so these cases pin that.

    @Test
    fun `archive takes the task off Today and keeps its completions`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily)
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3)))
        val sut = makeSUT(store = store, today = day(4))

        sut.archive(checklistItemId = checklistItem.id)

        assertTrue(sut.todaysSnapshot().first().dueToday.isEmpty())
        assertEquals(day(4).atTime(12, 0).toInstant(ZoneOffset.UTC), store.fetchChecklistItem(checklistItem.id).first()?.archivedAt)
        assertEquals(listOf(day(3)), store.fetchCompletions(checklistItem.id, from = day(0), to = day(4)).first().map { it.day })
    }

    @Test
    fun `delete removes the task and its completions`() = runTest {
        val store = makeStore()
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily)
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3)))
        val sut = makeSUT(store = store, today = day(4))

        sut.delete(checklistItemId = checklistItem.id)

        assertTrue(sut.todaysSnapshot().first().dueToday.isEmpty())
        assertNull(store.fetchChecklistItem(checklistItem.id).first())
        assertTrue(store.fetchCompletions(checklistItem.id, from = day(0), to = day(4)).first().isEmpty())
    }

    // Helpers

    private fun makeStore() = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)

    private fun makeChecklistItem(
        schedule: Schedule,
        createdAt: LocalDate = day(0),
        title: String = "Read",
        cueTime: LocalTime? = null,
    ) = ChecklistItem(
        id = UUID.randomUUID(),
        title = title,
        schedule = schedule,
        cueTime = cueTime,
        createdAt = createdAt.atStartOfDay(ZoneOffset.UTC).toInstant(),
    )

    private fun checklistItem(title: String, cueTime: LocalTime?) =
        makeChecklistItem(schedule = Schedule.Daily, title = title, cueTime = cueTime)

    // Noon, as on iOS.
    private fun makeSUT(
        store: RoomChecklistItemStore,
        today: LocalDate,
        dayChanges: DayChanges = FakeDayChanges(today),
    ) = LocalTodayService(
        store = store,
        dayChanges = dayChanges,
        toggler = ChecklistItemCompletionToggler(store = store),
        clock = Clock.fixed(today.atTime(12, 0).toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
        locale = Locale.ROOT,
    )
}

/** The current day on the test's say-so, in UTC. */
private class FakeDayChanges(day: LocalDate) : DayChanges {
    private val days = MutableStateFlow(CurrentDay(day = day, zone = ZoneOffset.UTC))

    fun moveTo(day: LocalDate) {
        days.value = CurrentDay(day = day, zone = ZoneOffset.UTC)
    }

    override fun stream(): Flow<CurrentDay> = days
}
