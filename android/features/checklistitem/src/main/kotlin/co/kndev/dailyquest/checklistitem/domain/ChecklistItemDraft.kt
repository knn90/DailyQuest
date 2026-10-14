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
            return buildList {
                when {
                    trimmedTitle.isEmpty() -> add(ChecklistItemValidationError.EMPTY_TITLE)
                    trimmedTitle.length > TITLE_MAX_LENGTH -> add(ChecklistItemValidationError.TITLE_TOO_LONG)
                }
                if (schedule is Schedule.Weekdays && schedule.days.isEmpty()) {
                    add(ChecklistItemValidationError.NO_WEEKDAY_SELECTED)
                }
            }
        }

    val isValid: Boolean get() = validationErrors.isEmpty()
}
