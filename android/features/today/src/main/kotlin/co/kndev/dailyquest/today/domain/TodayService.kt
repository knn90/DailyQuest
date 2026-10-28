package co.kndev.dailyquest.today.domain

import java.time.LocalDate
import java.util.UUID
import kotlinx.coroutines.flow.Flow

interface TodayService {
    /** Today's Tasks, pushed again whenever the stored Tasks or their Completions change. */
    fun todaysSnapshot(): Flow<TodaySnapshot>

    /** Completes the Task on [day] if it isn't, else clears that day's Completion. The new state arrives on [todaysSnapshot]. */
    suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate)

    /** Takes the Task off Today from now on, keeping it and its Completions, as the Task screen's Archive does. */
    suspend fun archive(checklistItemId: UUID)

    /** Removes the Task and its Completions for good, as the Task screen's Delete does. */
    suspend fun delete(checklistItemId: UUID)
}
