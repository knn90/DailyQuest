package co.kndev.dailyquest.checklistitem.domain

import co.kndev.dailyquest.core.domain.Schedule
import java.time.LocalTime

/** The Task screen's form: what the person has entered so far, valid or not. */
data class ChecklistItemDraft(
    val title: String = "",
    val details: String? = null,
    val schedule: Schedule = Schedule.Daily,
    val cueTime: LocalTime? = null,
) {
    companion object {
        const val TITLE_MAX_LENGTH = 80
    }

    val validationErrors: List<ChecklistItemValidationError>
        get() {
            val trimmedTitle = title.trim()
            return when {
                trimmedTitle.isEmpty() -> listOf(ChecklistItemValidationError.EMPTY_TITLE)
                trimmedTitle.length > TITLE_MAX_LENGTH -> listOf(ChecklistItemValidationError.TITLE_TOO_LONG)
                else -> emptyList()
            }
        }

    val isValid: Boolean get() = validationErrors.isEmpty()
}
