package co.kndev.dailyquest.today.data

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.time.Clock
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map

class LocalTodayService(
    private val store: RoomChecklistItemStore,
    private val clock: Clock,
    private val zone: ZoneId,
) : TodayService {
    override fun todaysSnapshot(): Flow<TodaySnapshot> = flow {
        val today = LocalDate.now(clock.withZone(zone))
        // One read of every Active task, partitioned here, as on iOS.
        store.fetchActiveChecklistItems()
            .map { checklistItems -> snapshot(checklistItems, today) }
            .collect { emit(it) }
    }

    private fun snapshot(checklistItems: List<ChecklistItem>, today: LocalDate): TodaySnapshot {
        val (due, off) = checklistItems.partition { it.schedule.isScheduled(on = today) }
        return TodaySnapshot(
            dueToday = due
                .sortedWith(byCueThenTitle)
                .map { TodayChecklistItem(id = it.id, title = it.title, details = it.details, cueTime = it.cueTime) },
            notScheduledToday = off
                .sortedWith(byCueThenTitle)
                .map { OffScheduleChecklistItem(id = it.id, title = it.title, schedule = it.schedule, cueTime = it.cueTime) },
        )
    }

    private companion object {
        /** Cue time ascending with untimed Tasks last, then title ignoring case. */
        val byCueThenTitle = compareBy<ChecklistItem, LocalTime?>(nullsLast()) { it.cueTime }
            .thenBy(String.CASE_INSENSITIVE_ORDER) { it.title }
    }
}
