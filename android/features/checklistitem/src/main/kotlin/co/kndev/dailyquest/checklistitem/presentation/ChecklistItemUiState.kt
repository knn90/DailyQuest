package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError

data class ChecklistItemUiState(
    val draft: ChecklistItemDraft = ChecklistItemDraft(),
    val isSaving: Boolean = false,
    /** The Task is stored; the screen closes. */
    val isSaved: Boolean = false,
) {
    val isValid: Boolean get() = draft.isValid

    val validationErrors: List<ChecklistItemValidationError> get() = draft.validationErrors

    /** The title field's supporting text. */
    val titleError: String?
        get() = validationErrors.firstOrNull { it in TITLE_ERRORS }?.message
}

private val TITLE_ERRORS = setOf(ChecklistItemValidationError.EMPTY_TITLE, ChecklistItemValidationError.TITLE_TOO_LONG)
