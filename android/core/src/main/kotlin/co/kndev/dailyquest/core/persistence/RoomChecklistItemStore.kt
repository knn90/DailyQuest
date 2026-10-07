package co.kndev.dailyquest.core.persistence

import androidx.room3.RoomDatabase
import androidx.sqlite.driver.bundled.BundledSQLiteDriver
import co.kndev.dailyquest.core.domain.ChecklistItem
import java.time.Instant
import java.time.LocalDate
import java.util.UUID
import kotlin.coroutines.CoroutineContext
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

/**
 * Saves and reads Tasks. Takes the database builder so the caller picks on-disk or in-memory, while
 * the driver, the query context and the pre-release destructive migration are set here, once.
 */
class RoomChecklistItemStore(
    databaseBuilder: RoomDatabase.Builder<DailyQuestDatabase>,
    queryContext: CoroutineContext,
) {
    sealed class StoreError : Exception() {
        object ChecklistItemNotFound : StoreError()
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

    private fun requireFound(rowsChanged: Int) {
        if (rowsChanged == 0) throw StoreError.ChecklistItemNotFound
    }
}
