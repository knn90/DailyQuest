package co.kndev.dailyquest.checklistitem.presentation

import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemValidationError
import co.kndev.dailyquest.core.ui.DeleteChecklistItemConfirmation

/** Every user-facing string on the Task screen, so the wording lives in one place. */
internal object ChecklistItemCopy {
    const val newTitle = "New Task"
    const val editTitle = "Edit Task"

    const val taskSectionHeader = "Task"
    const val titlePlaceholder = "Title"
    const val detailsPlaceholder = "Description"

    const val scheduleHeader = "Schedule"
    const val everyDayToggle = "Every day"
    const val notScheduledToday = "Not scheduled today"

    const val reminderHeader = "Reminder"
    const val remindMeToggle = "Remind me"
    const val reminderTimeLabel = "Time"

    const val archiveButton = "Archive task"
    const val deleteButton = "Delete task"
    const val confirmDeleteButton = DeleteChecklistItemConfirmation.deleteButton
    const val cancelButton = "Cancel"
    const val saveButton = "Save"

    const val emptyTitleMessage = "Give the task a title."
    const val noWeekdaySelectedMessage = "Pick at least one day."

    fun titleTooLongMessage(maxLength: Int): String = "Keep the title to $maxLength characters or fewer."
}

/** Shown as the offending field's supporting text, in the iOS wording. */
internal val ChecklistItemValidationError.message: String
    get() = when (this) {
        ChecklistItemValidationError.EMPTY_TITLE -> ChecklistItemCopy.emptyTitleMessage
        ChecklistItemValidationError.TITLE_TOO_LONG ->
            ChecklistItemCopy.titleTooLongMessage(maxLength = ChecklistItemDraft.TITLE_MAX_LENGTH)
        ChecklistItemValidationError.NO_WEEKDAY_SELECTED -> ChecklistItemCopy.noWeekdaySelectedMessage
    }
