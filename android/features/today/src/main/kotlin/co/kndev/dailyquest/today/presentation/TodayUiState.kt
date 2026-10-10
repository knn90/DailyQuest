package co.kndev.dailyquest.today.presentation

import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import java.time.LocalDate

data class TodayUiState(
    val day: LocalDate? = null,
    val dueToday: List<TodayChecklistItem> = emptyList(),
    val notScheduledToday: List<OffScheduleChecklistItem> = emptyList(),
) {
    /** The get-back-on-track nudge: any Due task missed yesterday. */
    val showsMissedYesterdayNudge: Boolean get() = dueToday.any { it.missedYesterday }

    /** The large empty state, reserved for having no Active tasks at all. */
    val showsFullEmptyState: Boolean get() = dueToday.isEmpty() && notScheduledToday.isEmpty()

    /** The small "nothing due today" line: nothing is Due, but Not scheduled today tasks exist. */
    val showsNothingDueLine: Boolean get() = dueToday.isEmpty() && notScheduledToday.isNotEmpty()

    val showsOffScheduleSection: Boolean get() = notScheduledToday.isNotEmpty()

    /** Expanded when nothing is Due, so the Tasks below aren't stranded under a closed section. */
    val offScheduleStartsExpanded: Boolean get() = dueToday.isEmpty()

    /** Due tasks already marked. Not scheduled today tasks are not in play, so they sit on neither side. */
    val markedCount: Int get() = dueToday.count { it.isCompletedToday }

    /** Due tasks, marked or not: one day progress segment each. */
    val dueCount: Int get() = dueToday.size
}
