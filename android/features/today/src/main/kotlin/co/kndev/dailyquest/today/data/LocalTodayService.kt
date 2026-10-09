package co.kndev.dailyquest.today.data

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemWithCompletedDays
import co.kndev.dailyquest.core.domain.StreakCalculator
import co.kndev.dailyquest.core.persistence.ChecklistItemCompletionToggler
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.text.Collator
import java.time.Clock
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.util.Locale
import java.util.UUID
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

class LocalTodayService(
    private val store: RoomChecklistItemStore,
    private val clock: Clock,
    private val zone: ZoneId,
    locale: Locale,
) : TodayService {
    private val toggler = ChecklistItemCompletionToggler(store = store, clock = clock, zone = zone)
    private val streakCalculator = StreakCalculator()
    private val titleOrder = Collator.getInstance(locale).apply { strength = Collator.SECONDARY }

    /** Cue time ascending with untimed Tasks last, then title in the locale's order, ignoring case. */
    private val byCueThenTitle = compareBy<ChecklistItem, LocalTime?>(nullsLast()) { it.cueTime }
        .thenBy(titleOrder) { it.title }

    // One read of every Active task with its Completions, partitioned here, as on iOS. Today is read per push,
    // so a change after midnight lands on the new day; the read is therefore not cut off at a fixed day.
    override fun todaysSnapshot(): Flow<TodaySnapshot> =
        store.allChecklistItemsWithCompletedDays(asOf = LocalDate.MAX, zone = zone)
            .map { entries -> snapshot(entries, today = LocalDate.now(clock.withZone(zone))) }

    override suspend fun toggleCompletion(checklistItemId: UUID) {
        toggler.toggle(checklistItemId = checklistItemId)
    }

    private fun snapshot(entries: List<ChecklistItemWithCompletedDays>, today: LocalDate): TodaySnapshot {
        val (due, off) = entries
            .sortedWith(compareBy(byCueThenTitle) { it.checklistItem })
            .partition { it.checklistItem.schedule.isScheduled(on = today) }
        return TodaySnapshot(
            dueToday = due.map { (checklistItem, completedDays) ->
                TodayChecklistItem(
                    id = checklistItem.id,
                    title = checklistItem.title,
                    details = checklistItem.details,
                    cueTime = checklistItem.cueTime,
                    isCompletedToday = today in completedDays,
                    currentStreak = currentStreak(checklistItem, completedDays, today),
                    missedYesterday = missedYesterday(checklistItem, completedDays, today),
                )
            },
            notScheduledToday = off.map { (checklistItem, completedDays) ->
                OffScheduleChecklistItem(
                    id = checklistItem.id,
                    title = checklistItem.title,
                    schedule = checklistItem.schedule,
                    cueTime = checklistItem.cueTime,
                    currentStreak = currentStreak(checklistItem, completedDays, today),
                )
            },
        )
    }

    private fun currentStreak(checklistItem: ChecklistItem, completedDays: Set<LocalDate>, today: LocalDate): Int =
        streakCalculator.currentStreak(
            completedDays = completedDays,
            schedule = checklistItem.schedule,
            asOf = today,
            createdAt = checklistItem.createdAt,
            zone = zone,
        )

    /** Never before the Task existed, so a Task created today has nothing to have missed. */
    private fun missedYesterday(checklistItem: ChecklistItem, completedDays: Set<LocalDate>, today: LocalDate): Boolean {
        val yesterday = today.minusDays(1)
        if (yesterday < checklistItem.createdAt.atZone(zone).toLocalDate()) return false
        return checklistItem.schedule.isScheduled(on = yesterday) && yesterday !in completedDays
    }
}
