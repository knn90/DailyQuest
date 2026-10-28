package co.kndev.dailyquest.today.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import co.kndev.dailyquest.today.domain.TodayService
import dagger.hilt.android.lifecycle.HiltViewModel
import java.util.UUID
import javax.inject.Inject
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

/**
 * Observes the database through [TodayService]: every change arrives on its own, so there is no reload, and a
 * toggle shows only once it is stored, with no optimistic update.
 */
@HiltViewModel
class TodayViewModel @Inject constructor(private val service: TodayService) : ViewModel() {
    val uiState: StateFlow<TodayUiState> = service.todaysSnapshot()
        .map { TodayUiState(day = it.day, dueToday = it.dueToday, notScheduledToday = it.notScheduledToday) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, TodayUiState())

    fun toggle(checklistItemId: UUID) {
        // Only Due tasks are completable: a Not scheduled today id, which has no check control, never writes one.
        val shown = uiState.value
        if (shown.dueToday.none { it.id == checklistItemId }) return
        val day = shown.day ?: return
        viewModelScope.launch { service.toggleCompletion(checklistItemId = checklistItemId, day = day) }
    }
    /** Takes a Due task off Today, silently, keeping its history. */
    fun archive(checklistItemId: UUID) = retire(checklistItemId) { service.archive(checklistItemId = it) }

    /** Removes a Due task and its Completions; the row asks first. */
    fun delete(checklistItemId: UUID) = retire(checklistItemId) { service.delete(checklistItemId = it) }

    // Only Due rows have the menu. A failure changes nothing stored, so Today, which shows what is stored, stays as
    // it was, as on iOS.
    private fun retire(checklistItemId: UUID, write: suspend (UUID) -> Unit) {
        if (uiState.value.dueToday.none { it.id == checklistItemId }) return
        viewModelScope.launch {
            try {
                write(checklistItemId)
            } catch (cancellation: CancellationException) {
                throw cancellation
            } catch (_: Exception) {
            }
        }
    }
}
