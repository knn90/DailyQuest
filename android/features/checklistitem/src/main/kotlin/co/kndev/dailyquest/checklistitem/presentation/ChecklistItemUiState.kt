package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError

data class ChecklistItemUiState(
    val draft: ChecklistItemDraft = ChecklistItemDraft(),
    /** Off until the first Save, so an untouched form doesn't open on an error. */
    val showsValidationErrors: Boolean = false,
    val isSaving: Boolean = false,
    /** The Task is stored; the screen closes. */
    val isSaved: Boolean = false,
) {
    val isValid: Boolean get() = draft.isValid

    val validationErrors: List<ChecklistItemValidationError> get() = draft.validationErrors

    /** The title field's supporting text, once errors are shown. */
    val titleError: String?
        get() = validationErrors.takeIf { showsValidationErrors }?.firstOrNull()?.message
}
