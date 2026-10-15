package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.time.LocalDate
import java.time.LocalTime

data class ChecklistItemUiState(
    /** The day the screen opened on, against which the draft's Schedule is Due or Not scheduled today. */
    val today: LocalDate,
    /** Editing a stored Task rather than creating one: "Edit Task", and the Archive and Delete buttons. */
    val isEditing: Boolean = false,
    val draft: ChecklistItemDraft = ChecklistItemDraft(),
    /** Edit mode's Task is still being read; the form shows its draft once it arrives. */
    val isLoading: Boolean = false,
    /** A save, archive or delete is under way. */
    val isSaving: Boolean = false,
    /** The Task is stored; the screen closes. */
    val isSaved: Boolean = false,
    /** The Task is archived; the screen closes. */
    val isArchived: Boolean = false,
    /** The Task and its Completions are deleted; the screen closes. */
    val isDeleted: Boolean = false,
) {
    /** The screen's work is done: it closes. */
    val isFinished: Boolean get() = isSaved || isArchived || isDeleted

    val isValid: Boolean get() = draft.isValid

    val validationErrors: List<ChecklistItemValidationError> get() = draft.validationErrors

    val isDaily: Boolean get() = draft.schedule == Schedule.Daily

    val selectedWeekdays: Set<Weekday>
        get() = (draft.schedule as? Schedule.Weekdays)?.days.orEmpty()

    fun isSelected(weekday: Weekday): Boolean = weekday in selectedWeekdays

    /** Whether the Reminder is on: the draft has a Cue time. */
    val hasCueTime: Boolean get() = draft.cueTime != null

    /** The time the Reminder row and picker show; the default until one is picked. */
    val cueTime: LocalTime get() = draft.cueTime ?: DEFAULT_CUE_TIME

    /** Whether the draft's Schedule leaves the Task off today's list. */
    val isNotScheduledToday: Boolean get() = !draft.schedule.isScheduled(on = today)

    /** The title field's supporting text. */
    val titleError: String?
        get() = validationErrors.firstOrNull { it in TITLE_ERRORS }?.message

    /** The weekday picker's supporting text. */
    val weekdaysError: String?
        get() = validationErrors.firstOrNull { it == ChecklistItemValidationError.NO_WEEKDAY_SELECTED }?.message
}

/** The Cue time a Reminder starts at when switched on, as on iOS. */
internal val DEFAULT_CUE_TIME: LocalTime = LocalTime.of(9, 0)

private val TITLE_ERRORS = setOf(ChecklistItemValidationError.EMPTY_TITLE, ChecklistItemValidationError.TITLE_TOO_LONG)
