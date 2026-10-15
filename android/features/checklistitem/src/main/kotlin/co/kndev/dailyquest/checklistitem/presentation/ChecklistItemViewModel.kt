package co.kndev.dailyquest.checklistitem.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDetailService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import dagger.assisted.Assisted
import dagger.assisted.AssistedFactory
import dagger.assisted.AssistedInject
import dagger.hilt.android.lifecycle.HiltViewModel
import java.time.Clock
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.util.UUID
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/**
 * Creates a Task, or edits, archives or deletes one. The draft lives here, so it outlasts rotation; it is dropped with
 * the screen, so close discards it. In edit mode the Task loads once, when the ViewModel is built, so a rotation can't
 * load it again over the person's edits.
 */
@HiltViewModel(assistedFactory = ChecklistItemViewModel.Factory::class)
class ChecklistItemViewModel @AssistedInject constructor(
    @Assisted private val mode: Mode,
    private val detailService: ChecklistItemDetailService,
    private val editorService: ChecklistItemEditorService,
    clock: Clock,
    zone: ZoneId,
) : ViewModel() {
    sealed interface Mode {
        data object Create : Mode

        data class Edit(val id: UUID) : Mode
    }

    @AssistedFactory
    interface Factory {
        fun create(mode: Mode): ChecklistItemViewModel
    }

    private val _uiState = MutableStateFlow(
        ChecklistItemUiState(today = LocalDate.now(clock.withZone(zone)), isEditing = mode is Mode.Edit),
    )
    val uiState: StateFlow<ChecklistItemUiState> = _uiState.asStateFlow()

    /** The Task loaded in edit mode: keeps its id, createdAt and archivedAt across a save. */
    private var loadedChecklistItem: ChecklistItem? = null

    /**
     * The weekday selection stashed when "Every day" is switched on, so switching it back off restores it instead of
     * starting from nothing. Session-only, never persisted.
     */
    private var rememberedWeekdays: Set<Weekday> = emptySet()

    init {
        if (mode is Mode.Edit) load(mode.id)
    }

    private fun load(id: UUID) {
        _uiState.update { it.copy(isLoading = true) }
        viewModelScope.launch {
            val checklistItem = detailService.checklistItem(id)
            loadedChecklistItem = checklistItem
            _uiState.update { state ->
                if (checklistItem == null) {
                    state.copy(isLoading = false)
                } else {
                    state.copy(
                        isLoading = false,
                        draft = ChecklistItemDraft(
                            title = checklistItem.title,
                            details = checklistItem.details,
                            schedule = checklistItem.schedule,
                            cueTime = checklistItem.cueTime,
                        ),
                    )
                }
            }
        }
    }

    fun setTitle(title: String) {
        _uiState.update { it.copy(draft = it.draft.copy(title = title)) }
    }

    fun setDetails(details: String) {
        _uiState.update { it.copy(draft = it.draft.copy(details = details.ifEmpty { null })) }
    }

    fun setDaily(isDaily: Boolean) {
        if (isDaily) rememberedWeekdays = _uiState.value.selectedWeekdays
        val schedule = if (isDaily) Schedule.Daily else Schedule.Weekdays(rememberedWeekdays)
        _uiState.update { it.copy(draft = it.draft.copy(schedule = schedule)) }
    }

    fun toggle(weekday: Weekday) {
        _uiState.update { state ->
            val days = state.selectedWeekdays.let { if (weekday in it) it - weekday else it + weekday }
            state.copy(draft = state.draft.copy(schedule = Schedule.Weekdays(days)))
        }
    }

    fun setHasCueTime(hasCueTime: Boolean) {
        _uiState.update { it.copy(draft = it.draft.copy(cueTime = if (hasCueTime) it.cueTime else null)) }
    }

    fun setCueTime(cueTime: LocalTime) {
        _uiState.update { it.copy(draft = it.draft.copy(cueTime = cueTime.withSecond(0).withNano(0))) }
    }

    fun save() {
        val shown = _uiState.value
        if (shown.isSaving || shown.isFinished || !shown.isValid) return
        val write: suspend () -> Unit = when (mode) {
            Mode.Create -> {
                { editorService.create(shown.draft) }
            }
            is Mode.Edit -> {
                val base = loadedChecklistItem ?: return
                val edited = base.copy(
                    title = shown.draft.title.trim(),
                    details = shown.draft.details,
                    schedule = shown.draft.schedule,
                    cueTime = shown.draft.cueTime,
                )
                ({ editorService.update(edited) })
            }
        }
        perform(write) { copy(isSaved = true) }
    }

    /** Takes the Task off Today, silently, keeping its history. Edit mode only. */
    fun archive() {
        val id = (mode as? Mode.Edit)?.id ?: return
        perform({ editorService.archive(id) }) { copy(isArchived = true) }
    }

    /** Removes the Task and its Completions; the screen asks first. Edit mode only. */
    fun delete() {
        val id = (mode as? Mode.Edit)?.id ?: return
        perform({ editorService.delete(id) }) { copy(isDeleted = true) }
    }

    /** Runs one write at a time; on success applies [succeeded], on failure leaves the screen open. */
    private fun perform(write: suspend () -> Unit, succeeded: ChecklistItemUiState.() -> ChecklistItemUiState) {
        val shown = _uiState.value
        if (shown.isSaving || shown.isFinished) return
        _uiState.update { it.copy(isSaving = true) }
        viewModelScope.launch {
            val ok = try {
                write()
                true
            } catch (cancellation: CancellationException) {
                throw cancellation
            } catch (_: Exception) {
                false
            }
            _uiState.update { state -> state.copy(isSaving = false).let { if (ok) it.succeeded() else it } }
        }
    }
}
