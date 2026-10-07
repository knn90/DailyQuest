package co.kndev.dailyquest.core.domain

import java.time.Instant
import java.time.LocalTime
import java.util.UUID
import org.junit.Assert.assertEquals
import org.junit.Test

class ChecklistItemTests {
    @Test
    fun `tasks with the same fields are equal regardless of weekday order`() {
        val id = UUID.randomUUID()
        val createdAt = Instant.EPOCH

        val sut = makeSUT(id, Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY, Weekday.FRIDAY)), createdAt)
        val other = makeSUT(id, Schedule.Weekdays(setOf(Weekday.FRIDAY, Weekday.MONDAY, Weekday.WEDNESDAY)), createdAt)

        assertEquals(sut, other)
    }

    private fun makeSUT(id: UUID, schedule: Schedule, createdAt: Instant) = ChecklistItem(
        id = id,
        title = "Read",
        details = "I am a reader",
        schedule = schedule,
        cueTime = LocalTime.of(7, 30),
        createdAt = createdAt,
    )
}
