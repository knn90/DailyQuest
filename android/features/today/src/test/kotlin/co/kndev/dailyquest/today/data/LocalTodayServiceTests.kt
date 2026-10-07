package co.kndev.dailyquest.today.data

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import co.kndev.dailyquest.today.day
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.time.Clock
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneOffset
import java.util.Locale
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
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

    // Off-schedule ordering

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

    private fun makeSUT(store: RoomChecklistItemStore, today: LocalDate) = LocalTodayService(
        store = store,
        // Noon, as on iOS.
        clock = Clock.fixed(today.atTime(12, 0).toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
        zone = ZoneOffset.UTC,
        locale = Locale.ROOT,
    )
}
