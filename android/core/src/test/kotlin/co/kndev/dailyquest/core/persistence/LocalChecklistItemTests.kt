package co.kndev.dailyquest.core.persistence

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.time.Instant
import java.time.LocalTime
import java.util.UUID
import org.junit.Assert.assertEquals
import org.junit.Test

class LocalChecklistItemTests {
    @Test
    fun `ChecklistItem round-trips through LocalChecklistItem`() {
        for (checklistItem in cases) {
            val sut = makeSUT(from = checklistItem)

            val domain = sut.toDomain()

            assertEquals(checklistItem, domain)
        }
    }

    @Test
    fun `a weekdays Schedule is stored as its kind and day names in week order`() {
        val checklistItem = makeChecklistItem(
            schedule = Schedule.Weekdays(setOf(Weekday.WEDNESDAY, Weekday.SUNDAY, Weekday.MONDAY)),
        )

        val sut = makeSUT(from = checklistItem)

        assertEquals("weekdays", sut.scheduleKind)
        assertEquals("MONDAY,WEDNESDAY,SUNDAY", sut.scheduleWeekdays)
    }

    @Test
    fun `a daily Schedule is stored as its kind with no day names`() {
        val checklistItem = makeChecklistItem(schedule = Schedule.Daily)

        val sut = makeSUT(from = checklistItem)

        assertEquals("daily", sut.scheduleKind)
        assertEquals("", sut.scheduleWeekdays)
    }

    @Test
    fun `an unknown day name is dropped rather than failing the read`() {
        val sut = makeSUT(
            from = makeChecklistItem(schedule = Schedule.Weekdays(setOf(Weekday.MONDAY))),
        ).copy(scheduleWeekdays = "MONDAY,FUNDAY")

        val domain = sut.toDomain()

        assertEquals(Schedule.Weekdays(setOf(Weekday.MONDAY)), domain.schedule)
    }

    @Test
    fun `ids, Cue times and moments are stored as UUID text, ISO time and epoch milliseconds`() {
        val sut = LocalChecklistItemConverters()
        val id = UUID.fromString("0b6f0a52-6e4b-4bb8-9d3a-6a0f3c1e2d4f")

        assertEquals("0b6f0a52-6e4b-4bb8-9d3a-6a0f3c1e2d4f", sut.fromUUID(id))
        assertEquals(id, sut.toUUID("0b6f0a52-6e4b-4bb8-9d3a-6a0f3c1e2d4f"))
        assertEquals("07:30", sut.fromLocalTime(LocalTime.of(7, 30)))
        assertEquals(LocalTime.of(7, 30), sut.toLocalTime("07:30"))
        assertEquals(1_704_067_200_000L, sut.fromInstant(Instant.parse("2024-01-01T00:00:00Z")))
        assertEquals(Instant.parse("2024-01-01T00:00:00Z"), sut.toInstant(1_704_067_200_000L))
    }

    private fun makeSUT(from: ChecklistItem) = LocalChecklistItem(from = from)

    private fun makeChecklistItem(schedule: Schedule) = ChecklistItem(
        id = UUID.randomUUID(),
        title = "Read",
        schedule = schedule,
        createdAt = Instant.EPOCH,
    )

    private val cases = listOf(
        // daily schedule, no cue, no optional metadata
        ChecklistItem(
            id = UUID.randomUUID(),
            title = "Drink water",
            schedule = Schedule.Daily,
            createdAt = Instant.EPOCH,
        ),
        // weekdays + full cue + details
        ChecklistItem(
            id = UUID.randomUUID(),
            title = "Read",
            details = "I am a reader",
            schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY, Weekday.FRIDAY)),
            cueTime = LocalTime.of(7, 30),
            createdAt = Instant.EPOCH,
        ),
        // archived task
        ChecklistItem(
            id = UUID.randomUUID(),
            title = "Old task",
            schedule = Schedule.Daily,
            createdAt = Instant.EPOCH,
            archivedAt = Instant.ofEpochSecond(1000),
        ),
        // Sunday-only schedule (iOS also drops the Cue minute; a LocalTime always has one)
        ChecklistItem(
            id = UUID.randomUUID(),
            title = "Hourly check-in",
            schedule = Schedule.Weekdays(setOf(Weekday.SUNDAY)),
            cueTime = LocalTime.of(9, 0),
            createdAt = Instant.EPOCH,
        ),
    )
}
