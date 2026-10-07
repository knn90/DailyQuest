package co.kndev.dailyquest.today.domain

import java.util.UUID
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class TodayChecklistItemTests {
    @Test
    fun `two items built from the same fields are equal`() {
        val id = UUID.randomUUID()
        val sut = makeSUT(id = id, title = "Read", details = "A chapter")
        val identical = makeSUT(id = id, title = "Read", details = "A chapter")

        assertEquals(identical, sut)
    }

    @Test
    fun `items that differ in a field are not equal`() {
        val id = UUID.randomUUID()
        val sut = makeSUT(id = id, title = "Read", details = null)
        val described = makeSUT(id = id, title = "Read", details = "A chapter")

        assertNotEquals(described, sut)
    }

    private fun makeSUT(id: UUID, title: String, details: String?) =
        TodayChecklistItem(id = id, title = title, details = details)
}
