package co.kndev.dailyquest.today.data

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemWithCompletedDays
import co.kndev.dailyquest.core.domain.StreakCalculator
import co.kndev.dailyquest.core.persistence.ChecklistItemCompletionToggler
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import co.kndev.dailyquest.today.domain.CurrentDay
import co.kndev.dailyquest.today.domain.DayChanges
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.text.Collator
import java.time.Clock
import java.time.LocalDate
import java.time.LocalTime
import java.util.Locale
import java.util.UUID
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.map

class LocalTodayService(
    private val store: RoomChecklistItemStore,
    private val dayChanges: DayChanges,
    private val toggler: ChecklistItemCompletionToggler,
    private val clock: Clock,
    locale: Locale,
) : TodayService {
    private val streakCalculator = StreakCalculator()
    private val titleOrder = Collator.getInstance(locale).apply { strength = Collator.SECONDARY }

    /** Cue time ascending with untimed Tasks last, then title in the locale's order, ignoring case. */
    private val byCueThenTitle = compareBy<ChecklistItem, LocalTime?>(nullsLast()) { it.cueTime }
        .thenBy(titleOrder) { it.title }

    // One read of every Active task with its Completions, partitioned here, as on iOS. A new day starts the read
    // again, which is the Day rollover.
    @OptIn(ExperimentalCoroutinesApi::class)
    override fun todaysSnapshot(): Flow<TodaySnapshot> = dayChanges.stream().flatMapLatest { today ->
        store.allChecklistItemsWithCompletedDays(asOf = today.day, zone = today.zone)
            .map { entries -> snapshot(entries, today) }
    }

    override suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate) {
        toggler.toggle(checklistItemId = checklistItemId, day = day)
    }

    override suspend fun archive(checklistItemId: UUID) {
        store.archive(checklistItemId, at = clock.instant())
    }

    override suspend fun delete(checklistItemId: UUID) {
        store.delete(checklistItemId)
    }

    private fun snapshot(entries: List<ChecklistItemWithCompletedDays>, today: CurrentDay): TodaySnapshot {
        val (due, off) = entries
            .sortedWith(compareBy(byCueThenTitle) { it.checklistItem })
            .partition { it.checklistItem.schedule.isScheduled(on = today.day) }
        return TodaySnapshot(
            day = today.day,
            dueToday = due.map { (checklistItem, completedDays) ->
                TodayChecklistItem(
                    id = checklistItem.id,
                    title = checklistItem.title,
                    details = checklistItem.details,
                    cueTime = checklistItem.cueTime,
                    isCompletedToday = today.day in completedDays,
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

    private fun currentStreak(checklistItem: ChecklistItem, completedDays: Set<LocalDate>, today: CurrentDay): Int =
        streakCalculator.currentStreak(
            completedDays = completedDays,
            schedule = checklistItem.schedule,
            asOf = today.day,
            createdAt = checklistItem.createdAt,
            zone = today.zone,
        )

    /** Never before the Task existed, so a Task created today has nothing to have missed. */
    private fun missedYesterday(checklistItem: ChecklistItem, completedDays: Set<LocalDate>, today: CurrentDay): Boolean {
        val yesterday = today.day.minusDays(1)
        if (yesterday < checklistItem.createdAt.atZone(today.zone).toLocalDate()) return false
        return checklistItem.schedule.isScheduled(on = yesterday) && yesterday !in completedDays
    }
}
