package co.kndev.dailyquest.today.domain

import java.util.UUID

interface TodayChecklistItemActions {
    suspend fun archive(checklistItemId: UUID)

    suspend fun delete(checklistItemId: UUID)
}
