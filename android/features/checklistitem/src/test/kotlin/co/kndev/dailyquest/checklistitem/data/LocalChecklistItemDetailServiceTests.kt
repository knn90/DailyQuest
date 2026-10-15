package co.kndev.dailyquest.checklistitem.data

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import java.time.Instant
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

// Ported: the two Task cases, which the edit form loads through. The completions cases arrive with the stat tiles and
// Heatmap that read them.
//
// Adapted: the names drop the colon in `checklistItem(id:)`, which a JVM method name cannot hold.
class LocalChecklistItemDetailServiceTests {
    @Test
    fun `checklistItem(id) returns the stored task`() = runTest {
        val store = makeStore()
        val sut = makeSUT(store = store)
        val checklistItem = ChecklistItem(id = UUID.randomUUID(), title = "Read", schedule = Schedule.Daily, createdAt = Instant.EPOCH)
        store.insert(checklistItem)

        val fetched = sut.checklistItem(id = checklistItem.id)

        assertEquals(checklistItem.id, fetched?.id)
    }

    @Test
    fun `checklistItem(id) returns nil for an unknown id`() = runTest {
        val sut = makeSUT(store = makeStore())

        val fetched = sut.checklistItem(id = UUID.randomUUID())

        assertNull(fetched)
    }

    // Helpers

    private fun makeStore() = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)

    private fun makeSUT(store: RoomChecklistItemStore) = LocalChecklistItemDetailService(store = store)
}
