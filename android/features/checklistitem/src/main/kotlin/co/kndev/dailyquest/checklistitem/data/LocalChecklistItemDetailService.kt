package co.kndev.dailyquest.checklistitem.data

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDetailService
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import java.util.UUID
import kotlinx.coroutines.flow.first

class LocalChecklistItemDetailService(private val store: RoomChecklistItemStore) : ChecklistItemDetailService {
    override suspend fun checklistItem(id: UUID): ChecklistItem? = store.fetchChecklistItem(id).first()
}
