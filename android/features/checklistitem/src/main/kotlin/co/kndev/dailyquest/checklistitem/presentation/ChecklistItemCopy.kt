package co.kndev.dailyquest.checklistitem.presentation

/** Every user-facing string on the Task screen, so the wording lives in one place. */
internal object ChecklistItemCopy {
    const val newTitle = "New Task"
    const val editTitle = "Edit Task"

    const val taskSectionHeader = "Task"
    const val titlePlaceholder = "Title"
    const val detailsPlaceholder = "Description"

    const val cancelButton = "Cancel"
    const val saveButton = "Save"

    const val emptyTitleMessage = "Give the task a title."
    const val noWeekdaySelectedMessage = "Pick at least one day."

    fun titleTooLongMessage(maxLength: Int): String = "Keep the title to $maxLength characters or fewer."
}
