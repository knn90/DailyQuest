package co.kndev.dailyquest.core

import java.time.DayOfWeek
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Test

class TestFixtureTests {
    @Test
    fun `day zero of the test fixture is a Monday`() {
        val day = LocalDate.of(2024, 1, 1)

        assertEquals(DayOfWeek.MONDAY, day.dayOfWeek)
    }
}
