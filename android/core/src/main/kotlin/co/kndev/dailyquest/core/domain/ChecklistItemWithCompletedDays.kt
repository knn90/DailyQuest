package co.kndev.dailyquest.core.domain

import java.time.LocalDate

/** A Task and the days it was completed, from its creation through the requested day inclusive. */
data class ChecklistItemWithCompletedDays(
    val checklistItem: ChecklistItem,
    val completedDays: Set<LocalDate>,
)
