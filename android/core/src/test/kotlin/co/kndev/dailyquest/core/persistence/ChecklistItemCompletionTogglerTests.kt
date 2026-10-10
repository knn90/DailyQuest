package co.kndev.dailyquest.core.persistence

import co.kndev.dailyquest.core.day
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import co.kndev.dailyquest.core.domain.Schedule
import java.time.LocalDate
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
        val (sut, store) = makeSUT()
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)

        val completed = sut.toggle(checklistItemId = checklistItem.id, day = day(4))

        assertTrue(completed)
        assertEquals(1, completions(store, checklistItem).size)

        val cleared = sut.toggle(checklistItemId = checklistItem.id, day = day(4))

        assertTrue(cleared)
        assertTrue(completions(store, checklistItem).isEmpty())
    }

    // Adapted: the caller gives the day, so there is no instant to round down.
    @Test
    fun `toggle stores the completion at start of day, not at the current instant`() = runTest {
        val (sut, store) = makeSUT()
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)

        sut.toggle(checklistItemId = checklistItem.id, day = day(4))

        assertEquals(listOf(day(4)), completions(store, checklistItem).map { it.day })
    }

    // Adapted: a Completion holds a day, not a time of day, so "earlier today" is today's Completion.
    @Test
    fun `toggle clears a completion logged earlier today`() = runTest {
        val (sut, store) = makeSUT()
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(4)))

        val cleared = sut.toggle(checklistItemId = checklistItem.id, day = day(4))

        assertTrue(cleared)
        assertTrue(completions(store, checklistItem).isEmpty())
    }

    // Adapted: the key allows one Completion per Task per day, so the second same-day insert is ignored and
    // there is never a second row for one toggle to strand.
    @Test
    fun `toggle clears every completion recorded today, not just the first`() = runTest {
        val (sut, store) = makeSUT()
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)
        repeat(2) {
            store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(4)))
        }

        sut.toggle(checklistItemId = checklistItem.id, day = day(4))

        assertTrue(completions(store, checklistItem).isEmpty())
    }

    @Test
    fun `toggle only considers today, leaving other days' completions untouched`() = runTest {
        val (sut, store) = makeSUT()
        val checklistItem = makeChecklistItem(createdAt = day(0))
        store.insert(checklistItem)
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(3)))

        // Yesterday's Completion must not read as "already completed", which would clear it instead of
        // completing today and silently break the Streak.
        sut.toggle(checklistItemId = checklistItem.id, day = day(4))

        assertEquals(listOf(day(3), day(4)), completions(store, checklistItem).map { it.day })
    }

    @Test
    fun `toggle reports no change when the task does not exist`() = runTest {
        val (sut, store) = makeSUT()
        val checklistItem = makeChecklistItem(createdAt = day(4))
        store.insert(checklistItem)

        val changed = sut.toggle(checklistItemId = UUID.randomUUID(), day = day(4))

        assertFalse(changed)
        assertTrue(completions(store, checklistItem).isEmpty())
    }

    // Helpers

    private fun makeSUT(): Pair<ChecklistItemCompletionToggler, RoomChecklistItemStore> {
        val store = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)
        return ChecklistItemCompletionToggler(store = store) to store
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
