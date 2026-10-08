package co.kndev.dailyquest.today.presentation

import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Test

class WeekdaySummaryFormatterTests {
    @Test
    fun `summarizes multiple weekdays in week order`() {
        val summary = WeekdaySummaryFormatter.string(Schedule.Weekdays(setOf(Weekday.THURSDAY, Weekday.MONDAY)), locale)

        assertEquals("Mon, Thu", summary)
    }

    @Test
    fun `summarizes a single weekday`() {
        val summary = WeekdaySummaryFormatter.string(Schedule.Weekdays(setOf(Weekday.SATURDAY)), locale)

        assertEquals("Sat", summary)
    }

    @Test
    fun `daily falls back to an every-day summary`() {
        val summary = WeekdaySummaryFormatter.string(Schedule.Daily, locale)

        assertEquals("Every day", summary)
    }

    // Helpers

    private val locale = Locale.US
}
