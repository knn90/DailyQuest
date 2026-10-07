package co.kndev.dailyquest.today.presentation

import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem

data class TodayUiState(
    val dueToday: List<TodayChecklistItem> = emptyList(),
    val notScheduledToday: List<OffScheduleChecklistItem> = emptyList(),
) {
    /** The large empty state, reserved for having no Active tasks at all. */
    val showsFullEmptyState: Boolean get() = dueToday.isEmpty() && notScheduledToday.isEmpty()

    /** The small "nothing due today" line: nothing is Due, but Not scheduled today tasks exist. */
    val showsNothingDueLine: Boolean get() = dueToday.isEmpty() && notScheduledToday.isNotEmpty()

    val showsOffScheduleSection: Boolean get() = notScheduledToday.isNotEmpty()

    /** Expanded when nothing is Due, so the Tasks below aren't stranded under a closed section. */
    val offScheduleStartsExpanded: Boolean get() = dueToday.isEmpty()
}
