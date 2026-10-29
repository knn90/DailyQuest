package co.kndev.dailyquest.checklistitem.domain

import co.kndev.dailyquest.core.domain.ChecklistItem
import java.util.UUID

/** Read access for the Task screen; writes go through [ChecklistItemEditorService]. */
interface ChecklistItemDetailService {
    /** The Task with [id], archived or not; null when there is none. */
    suspend fun checklistItem(id: UUID): ChecklistItem?
}
