package co.kndev.dailyquest.checklistitem.data

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationException
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import java.time.Clock
import java.util.UUID

class LocalChecklistItemEditorService(
    private val store: RoomChecklistItemStore,
    private val clock: Clock,
    private val makeID: () -> UUID = UUID::randomUUID,
) : ChecklistItemEditorService {
    override suspend fun create(draft: ChecklistItemDraft): ChecklistItem {
        draft.validationErrors.firstOrNull()?.let { throw ChecklistItemValidationException(it) }
        val checklistItem = ChecklistItem(
            id = makeID(),
            title = draft.title.trim(),
            details = draft.details,
            schedule = draft.schedule,
            cueTime = draft.cueTime,
            createdAt = clock.instant(),
        )
        store.insert(checklistItem)
        return checklistItem
    }

    override suspend fun update(checklistItem: ChecklistItem) {
        store.update(checklistItem)
    }

    override suspend fun archive(id: UUID) {
        store.archive(id, at = clock.instant())
    }

    override suspend fun delete(id: UUID) {
        store.delete(id)
    }
}
