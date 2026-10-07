package co.kndev.dailyquest.core.domain

sealed interface Schedule {
    data object Daily : Schedule

    data class Weekdays(val days: Set<Weekday>) : Schedule
}
