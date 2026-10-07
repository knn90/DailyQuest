package co.kndev.dailyquest.core.persistence

import android.content.Context
import androidx.room3.Room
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

    private fun requireFound(rowsChanged: Int) {
        if (rowsChanged == 0) throw StoreError.ChecklistItemNotFound
    }
}
