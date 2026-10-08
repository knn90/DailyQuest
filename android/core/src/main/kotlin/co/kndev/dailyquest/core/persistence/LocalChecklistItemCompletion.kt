package co.kndev.dailyquest.core.persistence

import androidx.room3.Entity
import androidx.room3.ForeignKey
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import java.time.LocalDate
import java.util.UUID

/** Keyed on the Task and the day, so a Task has at most one Completion per day. */
@Entity(
    tableName = "checklist_item_completion",
    primaryKeys = ["checklistItemId", "day"],
    foreignKeys = [
        ForeignKey(
            entity = LocalChecklistItem::class,
            parentColumns = ["id"],
            childColumns = ["checklistItemId"],
            onDelete = ForeignKey.CASCADE,
        ),
    ],
)
internal data class LocalChecklistItemCompletion(
    val checklistItemId: UUID,
    val day: LocalDate,
) {
    fun toDomain() = ChecklistItemCompletion(checklistItemId = checklistItemId, day = day)
}

internal fun LocalChecklistItemCompletion(from: ChecklistItemCompletion) =
    LocalChecklistItemCompletion(checklistItemId = from.checklistItemId, day = from.day)
