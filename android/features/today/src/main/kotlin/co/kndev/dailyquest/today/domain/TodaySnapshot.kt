package co.kndev.dailyquest.today.domain

import java.time.LocalDate

/** Both halves of Today from one read, so the two lists can't observe different moments, with the day they are for. */
data class TodaySnapshot(
    val day: LocalDate,
    val dueToday: List<TodayChecklistItem>,
    val notScheduledToday: List<OffScheduleChecklistItem>,
)
