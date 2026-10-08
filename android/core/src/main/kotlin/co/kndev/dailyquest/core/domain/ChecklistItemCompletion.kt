package co.kndev.dailyquest.core.domain

import java.time.LocalDate
import java.util.UUID

/** A Task done on [day]. The day is the one the person saw when they tapped, never re-bucketed later. */
data class ChecklistItemCompletion(
    val checklistItemId: UUID,
    val day: LocalDate,
)
