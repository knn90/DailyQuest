package co.kndev.dailyquest.today.presentation

import co.kndev.dailyquest.core.domain.Schedule
import java.time.format.TextStyle
import java.util.Locale

/** Formats a Task's raw [Schedule] into the short weekday summary on its off-schedule row, e.g. `Mon, Thu`. */
internal object WeekdaySummaryFormatter {
    fun string(schedule: Schedule, locale: Locale = Locale.getDefault()): String = when (schedule) {
        // Unreachable for an off-schedule Task (a daily Task is Due every day); handled defensively.
        Schedule.Daily -> "Every day"
        // Week order from Sunday, as iOS's weekday symbols.
        is Schedule.Weekdays -> schedule.days
            .sortedBy { it.ordinal }
            .joinToString(", ") { it.dayOfWeek.getDisplayName(TextStyle.SHORT, locale) }
    }
}
