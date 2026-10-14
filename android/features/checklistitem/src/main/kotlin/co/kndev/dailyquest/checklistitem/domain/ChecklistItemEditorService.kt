package co.kndev.dailyquest.checklistitem.domain

import co.kndev.dailyquest.core.domain.ChecklistItem

interface ChecklistItemEditorService {
    /** Saves [draft] as a new Task. Throws [ChecklistItemValidationException] when the draft is invalid. */
    suspend fun create(draft: ChecklistItemDraft): ChecklistItem

    /** Overwrites the stored Task that has [checklistItem]'s id. */
    suspend fun update(checklistItem: ChecklistItem)
}
