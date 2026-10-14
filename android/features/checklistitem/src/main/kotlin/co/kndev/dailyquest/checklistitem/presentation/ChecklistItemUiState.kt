package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.time.LocalDate

data class ChecklistItemUiState(
    /** The day the screen opened on, against which the draft's Schedule is Due or Not scheduled today. */
    val today: LocalDate,
    val draft: ChecklistItemDraft = ChecklistItemDraft(),
    val isSaving: Boolean = false,
    /** The Task is stored; the screen closes. */
    val isSaved: Boolean = false,
) {
    val isValid: Boolean get() = draft.isValid

    val validationErrors: List<ChecklistItemValidationError> get() = draft.validationErrors

    val isDaily: Boolean get() = draft.schedule == Schedule.Daily

    val selectedWeekdays: Set<Weekday>
        get() = (draft.schedule as? Schedule.Weekdays)?.days.orEmpty()

    fun isSelected(weekday: Weekday): Boolean = weekday in selectedWeekdays

    /** Whether the draft's Schedule leaves the Task off today's list. */
    val isNotScheduledToday: Boolean get() = !draft.schedule.isScheduled(on = today)

    /** The title field's supporting text. */
    val titleError: String?
        get() = validationErrors.firstOrNull { it in TITLE_ERRORS }?.message

    /** The weekday picker's supporting text. */
    val weekdaysError: String?
        get() = validationErrors.firstOrNull { it == ChecklistItemValidationError.NO_WEEKDAY_SELECTED }?.message
}

private val TITLE_ERRORS = setOf(ChecklistItemValidationError.EMPTY_TITLE, ChecklistItemValidationError.TITLE_TOO_LONG)
