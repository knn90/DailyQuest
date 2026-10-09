package co.kndev.dailyquest.today.domain

import co.kndev.dailyquest.core.domain.Schedule
import java.time.LocalTime
import java.util.UUID

/**
 * A Task that is Not scheduled today. A distinct projection from [TodayChecklistItem], not a subset: it carries
 * the raw [Schedule] so its row can summarise the weekdays.
 */
data class OffScheduleChecklistItem(
    val id: UUID,
    val title: String,
    val schedule: Schedule,
    val cueTime: LocalTime? = null,
    val currentStreak: Int = 0,
)
