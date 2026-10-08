package co.kndev.dailyquest.core.persistence

import androidx.room3.Embedded
import androidx.room3.Relation

internal data class LocalChecklistItemWithCompletions(
    @Embedded val checklistItem: LocalChecklistItem,
    @Relation(parentColumns = ["id"], entityColumns = ["checklistItemId"])
    val completions: List<LocalChecklistItemCompletion>,
)
