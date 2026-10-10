package co.kndev.dailyquest.today.domain

import java.time.LocalDate
import java.util.UUID
import kotlinx.coroutines.flow.Flow

interface TodayService {
    /** Today's Tasks, pushed again whenever the stored Tasks or their Completions change. */
    fun todaysSnapshot(): Flow<TodaySnapshot>

    /** Completes the Task on [day] if it isn't, else clears that day's Completion. The new state arrives on [todaysSnapshot]. */
    suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate)
}
