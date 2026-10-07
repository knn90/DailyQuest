package co.kndev.dailyquest.core.persistence

import androidx.room3.Entity
import androidx.room3.PrimaryKey
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import java.time.Instant
import java.time.LocalTime
import java.util.UUID

@Entity(tableName = "checklist_item")
internal data class LocalChecklistItem(
    @PrimaryKey val id: UUID,
    val title: String,
    val details: String?,
    val scheduleKind: String,
    val scheduleWeekdays: String,
    val cueTime: LocalTime?,
    val createdAt: Instant,
    val archivedAt: Instant?,
) {
    fun toDomain() = ChecklistItem(
        id = id,
        title = title,
        details = details,
        schedule = when (scheduleKind) {
            WEEKDAYS -> Schedule.Weekdays(
                scheduleWeekdays.split(DAY_SEPARATOR)
                    .mapNotNull { name -> Weekday.entries.firstOrNull { it.name == name } }
                    .toSet(),
            )
            else -> Schedule.Daily
        },
        cueTime = cueTime,
        createdAt = createdAt,
        archivedAt = archivedAt,
    )

    companion object {
        const val DAILY = "daily"
        const val WEEKDAYS = "weekdays"
        const val DAY_SEPARATOR = ","
    }
}

internal fun LocalChecklistItem(from: ChecklistItem) = LocalChecklistItem(
    id = from.id,
    title = from.title,
    details = from.details,
    scheduleKind = when (from.schedule) {
        Schedule.Daily -> LocalChecklistItem.DAILY
        is Schedule.Weekdays -> LocalChecklistItem.WEEKDAYS
    },
    scheduleWeekdays = when (val schedule = from.schedule) {
        Schedule.Daily -> ""
        is Schedule.Weekdays -> schedule.days
            .sortedBy { it.dayOfWeek }
            .joinToString(LocalChecklistItem.DAY_SEPARATOR) { it.name }
    },
    cueTime = from.cueTime,
    createdAt = from.createdAt,
    archivedAt = from.archivedAt,
)
