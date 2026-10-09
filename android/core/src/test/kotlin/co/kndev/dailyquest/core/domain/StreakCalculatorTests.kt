package co.kndev.dailyquest.core.domain

import co.kndev.dailyquest.core.day
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset
import org.junit.Assert.assertEquals
import org.junit.Test

// Kotlin names can't hold ":", so Swift's ": " reads " - ".
class StreakCalculatorTests {
    @Test
    fun `empty history has no streak`() {
        val sut = makeSUT()

        val current = sut.currentStreak(emptySet(), Schedule.Daily, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)
        val best = sut.bestStreak(emptySet(), Schedule.Daily, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(0, current)
        assertEquals(0, best)
    }

    @Test
    fun `daily - counts consecutive completed days up to today`() {
        val sut = makeSUT()
        val done = setOf(day(2), day(3), day(4))

        val current = sut.currentStreak(done, Schedule.Daily, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(3, current)
    }

    @Test
    fun `an incomplete today does not break the running streak`() {
        val sut = makeSUT()
        val done = setOf(day(2), day(3))

        val current = sut.currentStreak(done, Schedule.Daily, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(2, current)
    }

    @Test
    fun `daily - a missed scheduled day breaks the streak`() {
        val sut = makeSUT()
        // day 4 done, day 3 missed → only today counts
        val done = setOf(day(2), day(4))

        val current = sut.currentStreak(done, Schedule.Daily, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(1, current)
    }

    @Test
    fun `weekday-only - unscheduled days between scheduled days don't break the streak`() {
        val sut = makeSUT()
        // Mon/Wed/Fri schedule completed on Mon(0), Wed(2), Fri(4); Tue/Thu unscheduled.
        val done = setOf(day(0), day(2), day(4))
        val schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY, Weekday.FRIDAY))

        val current = sut.currentStreak(done, schedule, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(3, current)
    }

    @Test
    fun `weekday-only - streak continues across the weekend gap`() {
        val sut = makeSUT()
        // Mon–Fri schedule, created Fri(4); completed Fri(4) and the next Mon(7). Sat/Sun unscheduled.
        val done = setOf(day(4), day(7))
        val schedule = Schedule.Weekdays(
            setOf(Weekday.MONDAY, Weekday.TUESDAY, Weekday.WEDNESDAY, Weekday.THURSDAY, Weekday.FRIDAY),
        )

        val current = sut.currentStreak(done, schedule, asOf = day(7), createdAt = createdAt(day(4)), zone = zone)

        assertEquals(2, current)
    }

    @Test
    fun `weekday-only evaluated on an unscheduled day still counts prior scheduled completions`() {
        val sut = makeSUT()
        // Mon/Wed/Fri task evaluated on Thursday(3, unscheduled); completed Mon(0), Wed(2).
        val done = setOf(day(0), day(2))
        val schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY, Weekday.FRIDAY))

        val current = sut.currentStreak(done, schedule, asOf = day(3), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(2, current)
    }

    @Test
    fun `bestStreak returns the longest historical run, independent of the current streak`() {
        val sut = makeSUT()
        // daily, created day(0), asOf day(7). Runs: [0,1,2]=3, [4]=1, [6,7]=2.
        val done = setOf(day(0), day(1), day(2), day(4), day(6), day(7))

        val best = sut.bestStreak(done, Schedule.Daily, asOf = day(7), createdAt = createdAt(day(0)), zone = zone)
        val current = sut.currentStreak(done, Schedule.Daily, asOf = day(7), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(3, best)
        assertEquals(2, current)
    }

    @Test
    fun `bestStreak counts a weekday-only schedule across the weekend gap, breaking on a missed scheduled day`() {
        val sut = makeSUT()
        // Mon/Wed/Fri schedule. Completed wk1 Mon(0),Wed(2),Fri(4); skip wk2 Mon(7); Wed(9),Fri(11).
        val schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY, Weekday.FRIDAY))
        val done = setOf(day(0), day(2), day(4), day(9), day(11))

        val best = sut.bestStreak(done, schedule, asOf = day(11), createdAt = createdAt(day(0)), zone = zone)
        val current = sut.currentStreak(done, schedule, asOf = day(11), createdAt = createdAt(day(0)), zone = zone)

        // Runs over scheduled days: [Mon0,Wed2,Fri4]=3, then Mon7 missed → break, [Wed9,Fri11]=2.
        assertEquals(3, best)
        assertEquals(2, current)
    }

    @Test
    fun `bestStreak includes the current run when it is the longest`() {
        val sut = makeSUT()
        // daily, created day(0), asOf day(4). Miss day0; complete day1..4 → trailing run of 4 is best.
        val done = setOf(day(1), day(2), day(3), day(4))

        val best = sut.bestStreak(done, Schedule.Daily, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)
        val current = sut.currentStreak(done, Schedule.Daily, asOf = day(4), createdAt = createdAt(day(0)), zone = zone)

        assertEquals(4, best)
        assertEquals(4, current)
    }

    // Helpers

    private fun makeSUT() = StreakCalculator()

    private val zone = ZoneOffset.UTC

    private fun createdAt(day: LocalDate): Instant = day.atStartOfDay(zone).toInstant()
}
