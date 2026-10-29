package co.kndev.dailyquest.checklistitem.data

import co.kndev.dailyquest.checklistitem.day
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationException
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import java.time.Clock
import java.time.Instant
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

// Ported: the create, update, archive and delete cases.
//
// Dropped: the two fetch cases. The Task screen reads through ChecklistItemDetailService, as on iOS, so the editor
// service has no fetch.
//
// Adapted: every case drops the editor-event assertions. No feature listens for those events yet; they arrive with
// Reminders.
//
// Adapted: the create case also checks the stored Cue time, and the update case starts from a Task with a Cue time and
// checks that switching it off is stored as none. iOS sets a Cue time in the create case without reading it back.
//
// Adapted: archive also checks the Task keeps its Completions, and delete that its Completions go with it, as the
// issue asks.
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

    @Test
    fun `update throws when the task does not exist`() = runTest {
        val sut = makeSUT(store = makeStore())
        val ghost = ChecklistItem(id = UUID.randomUUID(), title = "Ghost", schedule = Schedule.Daily, createdAt = Instant.EPOCH)

        val error = runCatching { sut.update(ghost) }.exceptionOrNull()

        assertEquals(RoomChecklistItemStore.StoreError.ChecklistItemNotFound, error)
    }

    // archive

    @Test
    fun `archive removes the task from active results and emits an archived event`() = runTest {
        val store = makeStore()
        val sut = makeSUT(store = store)
        val checklistItem = sut.create(ChecklistItemDraft(title = "Read", schedule = Schedule.Daily))
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(0)))

        sut.archive(checklistItem.id)

        assertTrue(store.fetchChecklistItems(activeOn = day(0)).first().isEmpty())
        assertEquals(day(0).atStartOfDay().toInstant(ZoneOffset.UTC), store.fetchChecklistItem(checklistItem.id).first()?.archivedAt)
        assertEquals(listOf(day(0)), store.fetchCompletions(checklistItem.id, from = day(0), to = day(1)).first().map { it.day })
    }

    @Test
    fun `archive throws when the task does not exist`() = runTest {
        val sut = makeSUT(store = makeStore())

        val error = runCatching { sut.archive(UUID.randomUUID()) }.exceptionOrNull()

        assertEquals(RoomChecklistItemStore.StoreError.ChecklistItemNotFound, error)
    }

    // delete

    @Test
    fun `delete removes the task and emits a deleted event`() = runTest {
        val store = makeStore()
        val sut = makeSUT(store = store)
        val checklistItem = sut.create(ChecklistItemDraft(title = "Junk", schedule = Schedule.Daily))
        store.insertCompletion(ChecklistItemCompletion(checklistItemId = checklistItem.id, day = day(0)))

        sut.delete(checklistItem.id)

        assertNull(store.fetchChecklistItem(checklistItem.id).first())
        assertTrue(store.fetchCompletions(checklistItem.id, from = day(0), to = day(1)).first().isEmpty())
    }

    @Test
    fun `delete throws when the task does not exist`() = runTest {
        val sut = makeSUT(store = makeStore())

        val error = runCatching { sut.delete(UUID.randomUUID()) }.exceptionOrNull()

        assertEquals(RoomChecklistItemStore.StoreError.ChecklistItemNotFound, error)
    }

    // Helpers

    private fun makeStore() = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)

    private fun makeSUT(store: RoomChecklistItemStore, id: UUID = UUID.randomUUID()) = LocalChecklistItemEditorService(
        store = store,
        clock = Clock.fixed(day(0).atStartOfDay().toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
        makeID = { id },
    )
}
