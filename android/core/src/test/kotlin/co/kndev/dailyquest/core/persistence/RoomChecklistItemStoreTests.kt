package co.kndev.dailyquest.core.persistence

import co.kndev.dailyquest.core.day
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneOffset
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

    // Adapted: iOS spreads its Completions over one day by time of day; here they sit on separate days, one per
    // day, and the orphan check reads the Completion table directly instead of from a fresh context.
    @Test
    fun `delete removes the task and cascades its completions`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Junk", schedule = Schedule.Daily)
        sut.insert(checklistItem)
        sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(1)))
        sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(2)))

        sut.delete(id = checklistItem.id)

        assertNull(sut.fetchChecklistItem(id = checklistItem.id).first())
        assertTrue(sut.fetchCompletions(checklistItemId = checklistItem.id, from = day(0), to = day(10)).first().isEmpty())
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

    // Completions

    // Adapted: iOS times its Completion of day; here it is a whole day.
    @Test
    fun `insertCompletion attaches to the parent task`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Read", schedule = Schedule.Daily)
        sut.insert(checklistItem)
        val completion = ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(1))

        sut.insertCompletion(completion)

        val stored = sut.fetchCompletions(checklistItemId = checklistItem.id, from = day(0), to = day(10)).first()
        assertEquals(listOf(completion), stored)
    }

    @Test
    fun `insertCompletion throws when the parent task is missing`() = runTest {
        val sut = makeSUT()
        val completion = ChecklistItemCompletion(checklistItemId = UUID.randomUUID(), day = day(1))

        val error = runCatching { sut.insertCompletion(completion) }

        assertEquals(RoomChecklistItemStore.StoreError.ChecklistItemNotFound, error.exceptionOrNull())
    }

    // Adapted: iOS keeps and drops two times of one day; one Completion per day collapses that, so the kept and
    // dropped Completions sit on neighbouring days.
    @Test
    fun `deleteCompletion removes only the matching date`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Read", schedule = Schedule.Daily)
        sut.insert(checklistItem)
        val keep = ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(1))
        val drop = ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(2))
        sut.insertCompletion(keep)
        sut.insertCompletion(drop)

        sut.deleteCompletion(checklistItemId = checklistItem.id, day = drop.day)

        val remaining = sut.fetchCompletions(checklistItemId = checklistItem.id, from = day(0), to = day(10)).first()
        assertEquals(listOf(keep), remaining)
    }

    // Adapted: a JVM method name can't hold `[`, so iOS's "[from, to)" is spelt out; its times of day become
    // whole days, one per Completion.
    @Test
    fun `fetchCompletions returns only entries within from inclusive, to exclusive`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Read", schedule = Schedule.Daily)
        sut.insert(checklistItem)
        val before = ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(0))
        val inRangeA = ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(1))
        val inRangeB = ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(2))
        val upperBound = ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3))
        for (completion in listOf(before, inRangeA, inRangeB, upperBound)) {
            sut.insertCompletion(completion)
        }

        val result = sut.fetchCompletions(checklistItemId = checklistItem.id, from = day(1), to = day(3)).first()

        assertEquals(listOf(inRangeA, inRangeB), result)
    }

    // completedDays(for, upTo)

    // Adapted: Completions are whole days, so the iOS mid-day and hour-before-midnight instants become the day
    // before creation (excluded), the upTo day (included) and the day after (excluded). A JVM method name can't
    // hold `[` or `]`, so the title drops them.
    @Test
    fun `completedDays normalizes to midnights and spans createdAt to upTo inclusive`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Read", schedule = Schedule.Daily, createdAt = startOf(monday))
        sut.insert(checklistItem)
        for (completed in listOf(monday.minusDays(1), monday, monday.plusDays(1))) {
            sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = completed))
        }

        val days = sut.completedDays(checklistItem = checklistItem, upTo = monday, zone = ZoneOffset.UTC).first()

        assertEquals(setOf(monday), days)
    }

    @Test
    fun `completedDays returns an empty set when the task has no completions`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Read", schedule = Schedule.Daily, createdAt = startOf(monday))
        sut.insert(checklistItem)

        val days = sut.completedDays(checklistItem = checklistItem, upTo = monday, zone = ZoneOffset.UTC).first()

        assertTrue(days.isEmpty())
    }

    // checklistItemsWithCompletedDays(activeOn)

    // The batched read stands in for a per-Task completedDays call. Pin it to that path: any divergence in
    // filtering, bucketing or ordering shows up here rather than as drift between Today and the Widget.
    @Test
    fun `checklistItemsWithCompletedDays matches fetchChecklistItems + per-task completedDays`() = runTest {
        val sut = makeSUT()
        val daily = makeChecklistItem(title = "Daily", schedule = Schedule.Daily, createdAt = startOf(monday))
        val mondays = makeChecklistItem(
            title = "Mondays",
            schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)),
            createdAt = startOf(monday),
        )
        sut.insert(daily)
        sut.insert(mondays)
        for (checklistItem in listOf(daily, mondays)) {
            sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = monday))
        }

        val batched = sut.checklistItemsWithCompletedDays(activeOn = monday, zone = ZoneOffset.UTC).first()

        val expected = sut.fetchChecklistItems(activeOn = monday).first()
        assertEquals(expected, batched.map { it.checklistItem })
        for (checklistItem in expected) {
            val perChecklistItem = sut.completedDays(checklistItem = checklistItem, upTo = monday, zone = ZoneOffset.UTC).first()
            assertEquals(perChecklistItem, batched.first { it.checklistItem.id == checklistItem.id }.completedDays)
        }
    }

    @Test
    fun `checklistItemsWithCompletedDays applies the same weekday filter as fetchChecklistItems`() = runTest {
        val sut = makeSUT()
        sut.insert(
            makeChecklistItem(title = "Mondays", schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)), createdAt = startOf(monday)),
        )

        val onMonday = sut.checklistItemsWithCompletedDays(activeOn = monday, zone = ZoneOffset.UTC).first()
        val onFriday = sut.checklistItemsWithCompletedDays(activeOn = friday, zone = ZoneOffset.UTC).first()

        assertEquals(1, onMonday.size)
        assertTrue(onFriday.isEmpty())
    }

    @Test
    fun `checklistItemsWithCompletedDays excludes completions after the requested day`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Daily", schedule = Schedule.Daily, createdAt = startOf(monday))
        sut.insert(checklistItem)
        val laterInWeek = monday.plusDays(2)
        sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = monday))
        sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = laterInWeek))

        val entries = sut.checklistItemsWithCompletedDays(activeOn = monday, zone = ZoneOffset.UTC).first()

        assertEquals(setOf(monday), entries.first().completedDays)
    }

    // allChecklistItemsWithCompletedDays(asOf)

    // The primitive checklistItemsWithCompletedDays(activeOn) is defined in terms of: same Completion window,
    // same exclusions, minus the weekday filter.

    @Test
    fun `allChecklistItemsWithCompletedDays returns tasks not scheduled on the requested day`() = runTest {
        val sut = makeSUT()
        sut.insert(
            makeChecklistItem(title = "Mondays", schedule = Schedule.Weekdays(setOf(Weekday.MONDAY)), createdAt = startOf(monday)),
        )

        val unfiltered = sut.allChecklistItemsWithCompletedDays(asOf = friday, zone = ZoneOffset.UTC).first()

        assertEquals(listOf("Mondays"), unfiltered.map { it.checklistItem.title })
        assertTrue(sut.checklistItemsWithCompletedDays(activeOn = friday, zone = ZoneOffset.UTC).first().isEmpty())
    }

    @Test
    fun `allChecklistItemsWithCompletedDays excludes archived tasks`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Read", schedule = Schedule.Daily, createdAt = startOf(monday))
        sut.insert(checklistItem)
        sut.archive(id = checklistItem.id, at = startOf(monday))

        val entries = sut.allChecklistItemsWithCompletedDays(asOf = monday, zone = ZoneOffset.UTC).first()

        assertTrue(entries.isEmpty())
    }

    @Test
    fun `allChecklistItemsWithCompletedDays excludes completions after the requested day`() = runTest {
        val sut = makeSUT()
        val checklistItem = makeChecklistItem(title = "Daily", schedule = Schedule.Daily, createdAt = startOf(monday))
        sut.insert(checklistItem)
        val laterInWeek = monday.plusDays(2)
        sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = monday))
        sut.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = laterInWeek))

        val entries = sut.allChecklistItemsWithCompletedDays(asOf = monday, zone = ZoneOffset.UTC).first()

        assertEquals(setOf(monday), entries.first().completedDays)
    }

    // Helpers

    private fun makeSUT() = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)

    private fun makeChecklistItem(
        title: String,
        schedule: Schedule,
        createdAt: Instant = Instant.EPOCH,
    ) = ChecklistItem(id = UUID.randomUUID(), title = title, schedule = schedule, createdAt = createdAt)

    private fun startOf(day: LocalDate): Instant = day.atStartOfDay(ZoneOffset.UTC).toInstant()

    private val monday = day(0)
    private val friday = day(4)
}
