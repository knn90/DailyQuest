package co.kndev.dailyquest.core.persistence

import android.content.Context
import androidx.room3.Room
import androidx.room3.RoomDatabase
import androidx.sqlite.driver.bundled.BundledSQLiteDriver
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import co.kndev.dailyquest.core.domain.ChecklistItemWithCompletedDays
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID
import kotlin.coroutines.CoroutineContext
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

/**
 * Saves and reads Tasks. Build it with [onDisk] or [inMemory]: either way the driver, the query context and
 * the pre-release destructive migration are set here, once, and Room stays behind this type.
 */
class RoomChecklistItemStore private constructor(
    databaseBuilder: RoomDatabase.Builder<DailyQuestDatabase>,
    queryContext: CoroutineContext,
) {
    sealed class StoreError : Exception() {
        object ChecklistItemNotFound : StoreError()
    }

    companion object {
        private const val DATABASE_NAME = "dailyquest.db"

        fun onDisk(context: Context, queryContext: CoroutineContext) = RoomChecklistItemStore(
            Room.databaseBuilder<DailyQuestDatabase>(context, context.getDatabasePath(DATABASE_NAME).absolutePath),
            queryContext,
        )

        fun inMemory(queryContext: CoroutineContext) = RoomChecklistItemStore(
            Room.inMemoryDatabaseBuilder<DailyQuestDatabase>(),
            queryContext,
        )
    }

    private val dao = databaseBuilder
        .setDriver(BundledSQLiteDriver())
        .setQueryCoroutineContext(queryContext)
        .fallbackToDestructiveMigration(dropAllTables = true)
        .build()
        .checklistItemDao()

    suspend fun insert(checklistItem: ChecklistItem) {
        dao.insert(LocalChecklistItem(from = checklistItem))
    }

    suspend fun update(checklistItem: ChecklistItem) {
        requireFound(dao.update(LocalChecklistItem(from = checklistItem)))
    }

    suspend fun archive(id: UUID, at: Instant) {
        requireFound(dao.archive(id, archivedAt = at))
    }

    suspend fun delete(id: UUID) {
        requireFound(dao.delete(id))
    }

    /** The Task with [id], archived or not, so the editor can reopen it. */
    fun fetchChecklistItem(id: UUID): Flow<ChecklistItem?> =
        dao.checklistItem(id).map { it?.toDomain() }

    /** Every Active task, whatever its Schedule, ordered by creation then title. */
    fun fetchActiveChecklistItems(): Flow<List<ChecklistItem>> =
        dao.activeChecklistItems().map { locals -> locals.map { it.toDomain() } }

    /** The Active tasks Due on [activeOn]. The Schedule is checked here rather than in SQL, as on iOS. */
    fun fetchChecklistItems(activeOn: LocalDate): Flow<List<ChecklistItem>> =
        fetchActiveChecklistItems().map { items -> items.filter { it.schedule.isScheduled(on = activeOn) } }

    suspend fun insertCompletion(completion: ChecklistItemCompletion) {
        if (!dao.insertCompletion(LocalChecklistItemCompletion(from = completion))) {
            throw StoreError.ChecklistItemNotFound
        }
    }

    suspend fun deleteCompletion(checklistItemId: UUID, day: LocalDate) {
        dao.deleteCompletion(checklistItemId, day)
    }

    /** Completes the Task on [day] if it isn't, else clears that day's Completion. True when now completed. */
    suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate): Boolean =
        dao.toggleCompletion(checklistItemId, day) ?: throw StoreError.ChecklistItemNotFound

    /**
     * The days [checklistItem] was completed, from the day it was created in [zone] through [upTo] inclusive.
     * Today and the Widget both read through here so their Completion sets, and the Streaks from them, can't drift.
     */
    fun completedDays(checklistItem: ChecklistItem, upTo: LocalDate, zone: ZoneId): Flow<Set<LocalDate>> {
        val window = completionWindow(checklistItem.createdAt, upTo, zone)
        return fetchCompletions(
            checklistItemId = checklistItem.id,
            from = window.start,
            to = window.endInclusive.plusDays(1),
        ).map { completions -> completions.map { it.day }.toSet() }
    }

    /** The Task's Completions from [from] inclusive to [to] exclusive, oldest first. */
    fun fetchCompletions(checklistItemId: UUID, from: LocalDate, to: LocalDate): Flow<List<ChecklistItemCompletion>> =
        dao.completions(checklistItemId, from, to).map { locals -> locals.map { it.toDomain() } }

    /**
     * Every Active task with its completed days, from the day it was created in [zone] through [asOf] inclusive,
     * whatever its Schedule. One read of Tasks and Completions together, rather than one per Task.
     */
    fun allChecklistItemsWithCompletedDays(asOf: LocalDate, zone: ZoneId): Flow<List<ChecklistItemWithCompletedDays>> =
        dao.activeChecklistItemsWithCompletions().map { locals ->
            locals.map { local ->
                val window = completionWindow(local.checklistItem.createdAt, asOf, zone)
                ChecklistItemWithCompletedDays(
                    checklistItem = local.checklistItem.toDomain(),
                    completedDays = local.completions.map { it.day }.filter { it in window }.toSet(),
                )
            }
        }

    /** The Active tasks Due on [activeOn] with their completed days: the as-of read narrowed to what's Due. */
    fun checklistItemsWithCompletedDays(activeOn: LocalDate, zone: ZoneId): Flow<List<ChecklistItemWithCompletedDays>> =
        allChecklistItemsWithCompletedDays(asOf = activeOn, zone = zone)
            .map { entries -> entries.filter { it.checklistItem.schedule.isScheduled(on = activeOn) } }

    /** The days a Task's Completions count on: the day it was created in [zone] through [upTo] inclusive. */
    private fun completionWindow(createdAt: Instant, upTo: LocalDate, zone: ZoneId): ClosedRange<LocalDate> =
        // LocalDate.ofInstant needs API 34; min SDK is 26.
        createdAt.atZone(zone).toLocalDate()..upTo

    private fun requireFound(rowsChanged: Int) {
        if (rowsChanged == 0) throw StoreError.ChecklistItemNotFound
    }
}
