package co.kndev.dailyquest.checklistitem.domain

import co.kndev.dailyquest.core.domain.ChecklistItem
import java.util.UUID

interface ChecklistItemEditorService {
    /** Saves [draft] as a new Task. Throws [ChecklistItemValidationException] when the draft is invalid. */
    suspend fun create(draft: ChecklistItemDraft): ChecklistItem

    /** Overwrites the stored Task that has [checklistItem]'s id. */
    suspend fun update(checklistItem: ChecklistItem)

    /** Takes the Task with [id] off every list from now on, keeping it and its Completions. */
    suspend fun archive(id: UUID)

    /** Removes the Task with [id] and its Completions for good. */
    suspend fun delete(id: UUID)
}
