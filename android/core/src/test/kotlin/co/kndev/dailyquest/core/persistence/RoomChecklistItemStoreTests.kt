package co.kndev.dailyquest.core.persistence

import androidx.room3.Room
import co.kndev.dailyquest.core.day
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.time.Instant
import java.time.LocalTime
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RoomChecklistItemStoreTests {
    // ChecklistItem CRUD

    @Test
    fun `insert persists a task fetchable by activeOn for a daily schedule`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Drink water", schedule = Schedule.Daily)

        sut.insert(checklistItem)

        val active = sut.fetchChecklistItems(activeOn = day(0)).first()
        assertEquals(listOf(checklistItem), active)
    }

    @Test
    fun `update mutates persisted task fields`() = runTest {
        val sut = makeSUT()
        val original = makeChecklistItem(title = "Read", schedule = Schedule.Daily)
        sut.insert(original)
        val edited = ChecklistItem(
            id = original.id,
            title = "Read more",
            details = "Reader",
            schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.FRIDAY)),
            cueTime = LocalTime.of(7, 30),
            createdAt = original.createdAt,
        )

        sut.update(edited)

        val active = sut.fetchChecklistItems(activeOn = monday).first()
        assertEquals(listOf(edited), active)
    }

    @Test
    fun `update throws when the task does not exist`() = runTest {
        val sut = makeSUT()

        val error = runCatching { sut.update(makeChecklistItem(title = "Nope", schedule = Schedule.Daily)) }

        assertEquals(RoomChecklistItemStore.StoreError.ChecklistItemNotFound, error.exceptionOrNull())
    }

    @Test
    fun `archive hides the task from fetchChecklistItems(activeOn)`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Old", schedule = Schedule.Daily)
        sut.insert(checklistItem)

        sut.archive(id = checklistItem.id, at = Instant.ofEpochSecond(1000))

        val active = sut.fetchChecklistItems(activeOn = day(0)).first()
        assertTrue(active.isEmpty())
    }

    @Test
    fun `archive throws when the task does not exist`() = runTest {
        val sut = makeSUT()

        val error = runCatching { sut.archive(id = UUID.randomUUID(), at = Instant.ofEpochSecond(1000)) }

        assertEquals(RoomChecklistItemStore.StoreError.ChecklistItemNotFound, error.exceptionOrNull())
    }

    @Test
    fun `delete removes the task and cascades its completions`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Junk", schedule = Schedule.Daily)
        sut.insert(checklistItem)

        sut.delete(id = checklistItem.id)

        // Completions arrive in Android 06; the cascade assertion joins this case then.
        assertNull(sut.fetchChecklistItem(id = checklistItem.id).first())
    }

    @Test
    fun `delete throws when the task does not exist`() = runTest {
        val sut = makeSUT()

        val error = runCatching { sut.delete(id = UUID.randomUUID()) }

        assertEquals(RoomChecklistItemStore.StoreError.ChecklistItemNotFound, error.exceptionOrNull())
    }

    // fetchChecklistItem(id)

    @Test
    fun `fetchChecklistItem returns the persisted task regardless of schedule day`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Mon only", schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)))
        sut.insert(checklistItem)

        val fetched = sut.fetchChecklistItem(id = checklistItem.id).first()

        assertEquals(checklistItem, fetched)
    }

    @Test
    fun `fetchChecklistItem returns an archived task so the editor can reopen it`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Archived", schedule = Schedule.Daily)
        sut.insert(checklistItem)
        sut.archive(id = checklistItem.id, at = Instant.ofEpochSecond(500))

        val fetched = sut.fetchChecklistItem(id = checklistItem.id).first()

        assertEquals(checklistItem.id, fetched?.id)
        assertEquals(Instant.ofEpochSecond(500), fetched?.archivedAt)
    }

    @Test
    fun `fetchChecklistItem returns nil when no task matches the id`() = runTest {
        val sut = makeSUT()

        val fetched = sut.fetchChecklistItem(id = UUID.randomUUID()).first()

        assertNull(fetched)
    }

    // fetchChecklistItems(activeOn)

    @Test
    fun `fetchChecklistItems filters weekdays schedule by the requested day`() = runTest {
        val sut = makeSUT()
        val mondayOnly = makeChecklistItem(title = "Mon", schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)))
        val friOnly = makeChecklistItem(title = "Fri", schedule = Schedule.Weekdays(setOf(Weekday.FRIDAY)))
        val everyDay = makeChecklistItem(title = "Daily", schedule = Schedule.Daily)
        sut.insert(mondayOnly)
        sut.insert(friOnly)
        sut.insert(everyDay)

        val onMonday = sut.fetchChecklistItems(activeOn = monday).first()

        assertEquals(setOf(mondayOnly.id, everyDay.id), onMonday.map { it.id }.toSet())

        val onFriday = sut.fetchChecklistItems(activeOn = friday).first()

        assertEquals(setOf(friOnly.id, everyDay.id), onFriday.map { it.id }.toSet())
    }

    // fetchActiveChecklistItems()

    @Test
    fun `fetchActiveChecklistItems returns every non-archived task regardless of weekday, sorted`() = runTest {
        val sut = makeSUT()
        val daily = makeChecklistItem(title = "Daily", schedule = Schedule.Daily, createdAt = Instant.ofEpochSecond(0))
        val friOnly = makeChecklistItem(
            title = "Fri",
            schedule = Schedule.Weekdays(setOf(Weekday.FRIDAY)),
            createdAt = Instant.ofEpochSecond(100),
        )
        val archived = makeChecklistItem(title = "Archived", schedule = Schedule.Daily, createdAt = Instant.ofEpochSecond(200))
        sut.insert(daily)
        sut.insert(friOnly)
        sut.insert(archived)
        sut.archive(id = archived.id, at = Instant.ofEpochSecond(300))

        val active = sut.fetchActiveChecklistItems().first()

        // Friday-only task is included even though no day is requested; archived is excluded.
        assertEquals(listOf(daily.id, friOnly.id), active.map { it.id })
    }

    @Test
    fun `fetchActiveChecklistItems returns an empty array when there are no active tasks`() = runTest {
        val sut = makeSUT()

        assertTrue(sut.fetchActiveChecklistItems().first().isEmpty())
    }

    // Helpers

    private fun makeSUT() = RoomChecklistItemStore(
        databaseBuilder = Room.inMemoryDatabaseBuilder<DailyQuestDatabase>(),
        queryContext = Dispatchers.IO,
    )

    private fun makeChecklistItem(
        title: String,
        schedule: Schedule,
        createdAt: Instant = Instant.EPOCH,
    ) = ChecklistItem(id = UUID.randomUUID(), title = title, schedule = schedule, createdAt = createdAt)

    private val monday = day(0)
    private val friday = day(4)
}
