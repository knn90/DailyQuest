package co.kndev.dailyquest.core

import java.time.DayOfWeek
import org.junit.Assert.assertEquals
import org.junit.Test

class TestFixtureTests {
    @Test
    fun `day zero of the test fixture is a Monday`() {
        val sut = day(0)

        assertEquals(DayOfWeek.MONDAY, sut.dayOfWeek)
    }
}
