package co.kndev.dailyquest.core.persistence

import co.kndev.dailyquest.core.day
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import co.kndev.dailyquest.core.domain.Schedule
import java.time.Clock
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZoneOffset
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ChecklistItemCompletionTogglerTests {
    @Test
    fun `toggle completes an uncompleted task, then clears it again`() = runTest {
        val (sut, store) = makeSUT(today = day(4))
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)

        val completed = sut.toggle(checklistItemId = checklistItem.id)

        assertTrue(completed)
        assertEquals(1, completions(store, checklistItem).size)

        val cleared = sut.toggle(checklistItemId = checklistItem.id)

        assertTrue(cleared)
        assertTrue(completions(store, checklistItem).isEmpty())
    }

    @Test
    fun `toggle stores the completion at start of day, not at the current instant`() = runTest {
        // 23:59: a Completion takes the day the clock reads, not the moment.
        val (sut, store) = makeSUT(now = day(4).atTime(23, 59))
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)

        sut.toggle(checklistItemId = checklistItem.id)

        assertEquals(listOf(day(4)), completions(store, checklistItem).map { it.day })
    }

    // Adapted: a Completion holds a day, not a time of day, so "earlier today" is today's Completion.
    @Test
    fun `toggle clears a completion logged earlier today`() = runTest {
        val (sut, store) = makeSUT(now = day(4).atTime(23, 59))
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(4)))

        val cleared = sut.toggle(checklistItemId = checklistItem.id)

        assertTrue(cleared)
        assertTrue(completions(store, checklistItem).isEmpty())
    }

    // Adapted: the key allows one Completion per Task per day, so the second same-day insert is ignored and
    // there is never a second row for one toggle to strand.
    @Test
    fun `toggle clears every completion recorded today, not just the first`() = runTest {
        val (sut, store) = makeSUT(today = day(4))
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)
        repeat(2) {
            store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(4)))
        }

        sut.toggle(checklistItemId = checklistItem.id)

        assertTrue(completions(store, checklistItem).isEmpty())
    }

    @Test
    fun `toggle only considers today, leaving other days' completions untouched`() = runTest {
        val (sut, store) = makeSUT(today = day(4))
        val checklistItem = makeChecklistItem(createdAt = day(0))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3)))

        // Yesterday's Completion must not read as "already completed", which would clear it instead of
        // completing today and silently break the Streak.
        sut.toggle(checklistItemId = checklistItem.id)

        assertEquals(listOf(day(3), day(4)), completions(store, checklistItem).map { it.day })
    }

    @Test
    fun `toggle reports no change when the task does not exist`() = runTest {
        val (sut, store) = makeSUT(today = day(4))
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)

        val changed = sut.toggle(checklistItemId = UUID.randomUUID())

        assertFalse(changed)
        assertTrue(completions(store, checklistItem).isEmpty())
    }

    // Added: Swift's toggler holds one Calendar; here the time zone is asked for at each toggle.
    @Test
    fun `toggle uses the time zone the device is in at the tap`() = runTest {
        var zone: ZoneId = ZoneOffset.UTC
        val (sut, store) = makeSUT(now = day(4).atTime(23, 0), zone = { zone })
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)

        zone = ZoneOffset.ofHours(2)
        sut.toggle(checklistItemId = checklistItem.id)

        assertEquals(listOf(day(5)), completions(store, checklistItem).map { it.day })
    }

    // Helpers

    private fun makeSUT(today: LocalDate) = makeSUT(now = today.atTime(LocalTime.NOON))

    private fun makeSUT(
        now: LocalDateTime,
        zone: () -> ZoneId = { ZoneOffset.UTC },
    ): Pair<ChecklistItemCompletionToggler, RoomChecklistItemStore> {
        val store = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)
        val clock = Clock.fixed(now.toInstant(ZoneOffset.UTC), ZoneOffset.UTC)
        return ChecklistItemCompletionToggler(store = store, clock = clock, zone = zone) to store
    }

    private fun makeChecklistItem(createdAt: LocalDate) = ChecklistItem(
        id = UUID.randomUUID(),
        title = "Read",
        schedule = Schedule.Daily,
        createdAt = createdAt.atStartOfDay(ZoneOffset.UTC).toInstant(),
    )

    /**
     * Every Completion on record for [checklistItem], whatever the day: an unbounded window, so a write landing
     * on an unexpected day reads back as a failure rather than as "no completions".
     */
    private suspend fun completions(
        store: RoomChecklistItemStore,
        checklistItem: ChecklistItem,
    ): List<ChecklistItemCompletion> =
        store.fetchCompletions(checklistItemId = checklistItem.id, from = distantPast, to = distantFuture).first()

    // Four-digit years: LocalDate.MIN and MAX carry a sign that breaks the stored ISO text's ordering.
    private val distantPast = LocalDate.of(0, 1, 1)
    private val distantFuture = LocalDate.of(9999, 12, 31)
}
