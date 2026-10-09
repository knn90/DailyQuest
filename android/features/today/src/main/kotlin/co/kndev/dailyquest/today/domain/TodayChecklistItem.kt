package co.kndev.dailyquest.today.domain

import java.time.LocalTime
import java.util.UUID

/** A Task Due today, as its Today row shows it. */
data class TodayChecklistItem(
    val id: UUID,
    val title: String,
    val details: String? = null,
    val cueTime: LocalTime? = null,
    val isCompletedToday: Boolean = false,
    val currentStreak: Int = 0,
    /** Due yesterday and not done, which shows the get-back-on-track nudge. */
    val missedYesterday: Boolean = false,
)
