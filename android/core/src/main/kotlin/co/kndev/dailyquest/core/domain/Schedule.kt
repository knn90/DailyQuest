package co.kndev.dailyquest.core.domain

import java.time.LocalDate

sealed interface Schedule {
    data object Daily : Schedule

    data class Weekdays(val days: Set<Weekday>) : Schedule

    /** Whether a Task on this Schedule is Due on [on]: daily always is, weekdays when [on]'s weekday is chosen. */
    fun isScheduled(on: LocalDate): Boolean = when (this) {
        Daily -> true
        is Weekdays -> days.any { it.dayOfWeek == on.dayOfWeek }
    }
}
