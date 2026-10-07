package co.kndev.dailyquest.today.domain

/** Both halves of Today from one read, so the two lists can't observe different moments. */
data class TodaySnapshot(
    val dueToday: List<TodayChecklistItem>,
    val notScheduledToday: List<OffScheduleChecklistItem>,
)
