package co.kndev.dailyquest.checklistitem.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import dagger.hilt.android.lifecycle.HiltViewModel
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
) : ViewModel() {
    private val _uiState = MutableStateFlow(ChecklistItemUiState())
    val uiState: StateFlow<ChecklistItemUiState> = _uiState.asStateFlow()

    fun setTitle(title: String) {
        _uiState.update { it.copy(draft = it.draft.copy(title = title)) }
    }

    fun setDetails(details: String) {
        _uiState.update { it.copy(draft = it.draft.copy(details = details.ifEmpty { null })) }
    }

    fun save() {
        val shown = _uiState.value
        if (shown.isSaving || shown.isSaved) return
        if (!shown.isValid) {
            _uiState.update { it.copy(showsValidationErrors = true) }
            return
        }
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
