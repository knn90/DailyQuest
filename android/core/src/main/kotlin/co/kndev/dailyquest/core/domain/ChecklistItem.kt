package co.kndev.dailyquest.core.domain

import java.time.Instant
import java.time.LocalTime
import java.util.UUID

data class ChecklistItem(
    val id: UUID,
    val title: String,
    val details: String? = null,
    val schedule: Schedule,
    val cueTime: LocalTime? = null,
    val createdAt: Instant,
    val archivedAt: Instant? = null,
)
