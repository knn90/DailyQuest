package co.kndev.dailyquest.checklistitem.domain

enum class ChecklistItemValidationError {
    EMPTY_TITLE,
    TITLE_TOO_LONG,
    NO_WEEKDAY_SELECTED,
}
