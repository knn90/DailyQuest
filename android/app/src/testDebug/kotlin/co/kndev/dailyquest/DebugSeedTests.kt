package co.kndev.dailyquest

import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneOffset
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Test

class DebugSeedTests {
    @Test
    fun `seeding inserts Meditate, created 120 days ago`() = runTest {
        val store = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)
        val sut = makeSUT(store)

        sut.run()

        val seeded = store.fetchActiveChecklistItems().first().single()
        assertEquals("Meditate", seeded.title)
        assertEquals("Ten quiet minutes before the day starts", seeded.details)
        assertEquals(day(-120).atStartOfDay(ZoneOffset.UTC).toInstant(), seeded.createdAt)
    }

    @Test
    fun `seeding again inserts nothing more`() = runTest {
        val store = RoomChecklistItemStore.inMemory(queryContext = Dispatchers.IO)
        makeSUT(store).run()

        makeSUT(store).run()

        assertEquals(listOf("Meditate"), store.fetchActiveChecklistItems().first().map { it.title })
    }

    private fun makeSUT(store: RoomChecklistItemStore) = DebugSeed(
        store = store,
        clock = Clock.fixed(day(0).atTime(12, 0).toInstant(ZoneOffset.UTC), ZoneOffset.UTC),
        zone = ZoneOffset.UTC,
    )

    private fun day(n: Long): LocalDate = LocalDate.of(2024, 1, 1).plusDays(n)
}
