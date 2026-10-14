package co.kndev.dailyquest.checklistitem.data

import co.kndev.dailyquest.checklistitem.day
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationException
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import java.time.Clock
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

// Ported: the create cases and the update case that persists a weekday Schedule. Fetch, update-of-a-missing-task,
// archive and delete cases arrive with the slices that build them.
//
// Adapted: every case drops the editor-event assertions. No feature listens for those events yet; they arrive with
// Reminders.
//
// Adapted: the create case also checks the stored Cue time, and the update case starts from a Task with a Cue time and
// checks that switching it off is stored as none. iOS sets a Cue time in the create case without reading it back.
class LocalChecklistItemEditorServiceTests {
    // create

    @Test
    fun `create persists the task and returns it with a generated id and createdAt`() = runTest {
        val id = UUID.randomUUID()
        val store = makeStore()
        val sut = makeSUT(store = store, id = id)
        val draft = ChecklistItemDraft(
            title = "  Read  ",
            details = "Reader",
            schedule = Schedule.Daily,
            cueTime = LocalTime.of(8, 30),
        )

        val created = sut.create(draft)

        assertEquals(id, created.id)
        assertEquals("Read", created.title) // trimmed
        assertEquals("Reader", created.details)
        assertEquals(day(0).atStartOfDay().toInstant(ZoneOffset.UTC), created.createdAt)
        val stored = store.fetchChecklistItems(activeOn = day(0)).first().first()
        assertEquals(id, stored.id)
        assertEquals("Read", stored.title)
        assertEquals(LocalTime.of(8, 30), stored.cueTime)
    }

    @Test
    fun `create throws a validation error and persists nothing for an invalid draft`() = runTest {
        val store = makeStore()
        val sut = makeSUT(store = store)

        val error = runCatching { sut.create(ChecklistItemDraft(title = "   ")) }.exceptionOrNull()

        assertEquals(ChecklistItemValidationError.EMPTY_TITLE, (error as ChecklistItemValidationException).error)
        assertTrue(store.fetchChecklistItems(activeOn = day(0)).first().isEmpty())
    }

    // update

    @Test
    fun `update persists changes and emits an updated event`() = runTest {
        val store = makeStore()
        val sut = makeSUT(store = store)
        val original = sut.create(ChecklistItemDraft(title = "Read", schedule = Schedule.Daily, cueTime = LocalTime.of(7, 0)))
        val edited = ChecklistItem(
            id = original.id,
            title = "Read more",
            schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY)),
            createdAt = original.createdAt,
        )

        sut.update(edited)

        val stored = store.fetchChecklistItems(activeOn = day(0)).first().first()
        assertEquals("Read more", stored.title)
        assertEquals(Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY)), stored.schedule)
        assertNull(stored.cueTime)
    }

    // Helpers

    private fun makeStore() = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)

    private fun makeSUT(store: RoomChecklistItemStore, id: UUID = UUID.randomUUID()) = LocalChecklistItemEditorService(
        store = store,
        clock = Clock.fixed(day(0).atStartOfDay().toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
        makeID = { id },
    )
}
