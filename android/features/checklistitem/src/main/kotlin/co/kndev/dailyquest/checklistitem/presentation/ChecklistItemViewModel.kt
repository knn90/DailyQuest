package co.kndev.dailyquest.checklistitem.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import dagger.hilt.android.lifecycle.HiltViewModel
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import javax.inject.Inject
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/** Creates a Task. The draft lives here, so it outlasts rotation; it is dropped with the screen, so close discards it. */
@HiltViewModel
class ChecklistItemViewModel @Inject constructor(
    private val editorService: ChecklistItemEditorService,
    clock: Clock,
    zone: ZoneId,
) : ViewModel() {
    private val _uiState = MutableStateFlow(ChecklistItemUiState(today = LocalDate.now(clock.withZone(zone))))
    val uiState: StateFlow<ChecklistItemUiState> = _uiState.asStateFlow()

    /**
     * The weekday selection stashed when "Every day" is switched on, so switching it back off restores it instead of
     * starting from nothing. Session-only, never persisted.
     */
    private var rememberedWeekdays: Set<Weekday> = emptySet()

    fun setTitle(title: String) {
        _uiState.update { it.copy(draft = it.draft.copy(title = title)) }
    }

    fun setDetails(details: String) {
        _uiState.update { it.copy(draft = it.draft.copy(details = details.ifEmpty { null })) }
    }

    fun setDaily(isDaily: Boolean) {
        _uiState.update { state ->
            val schedule = if (isDaily) {
                rememberedWeekdays = state.selectedWeekdays
                Schedule.Daily
            } else {
                Schedule.Weekdays(rememberedWeekdays)
            }
            state.copy(draft = state.draft.copy(schedule = schedule))
        }
    }

    fun toggle(weekday: Weekday) {
        _uiState.update { state ->
            val days = state.selectedWeekdays.let { if (weekday in it) it - weekday else it + weekday }
            state.copy(draft = state.draft.copy(schedule = Schedule.Weekdays(days)))
        }
    }

    fun save() {
        val shown = _uiState.value
        if (shown.isSaving || shown.isSaved || !shown.isValid) return
        _uiState.update { it.copy(isSaving = true) }
        viewModelScope.launch {
            val saved = try {
                editorService.create(shown.draft)
                true
            } catch (cancellation: CancellationException) {
                throw cancellation
            } catch (_: Exception) {
                false
            }
            _uiState.update { it.copy(isSaving = false, isSaved = saved) }
        }
    }
}
