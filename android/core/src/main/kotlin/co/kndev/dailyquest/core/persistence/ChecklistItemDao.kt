package co.kndev.dailyquest.core.persistence

import androidx.room3.Dao
import androidx.room3.Insert
import androidx.room3.OnConflictStrategy
import androidx.room3.Query
import androidx.room3.Transaction
import androidx.room3.Update
import java.time.Instant
import java.time.LocalDate
import java.util.UUID
import kotlinx.coroutines.flow.Flow

@Dao
internal interface ChecklistItemDao {
    @Insert
    suspend fun insert(checklistItem: LocalChecklistItem)

    // update, archive and delete return the rows changed: 0 when no Task has the id.

    @Update
    suspend fun update(checklistItem: LocalChecklistItem): Int

    @Query("UPDATE checklist_item SET archivedAt = :archivedAt WHERE id = :id")
    suspend fun archive(id: UUID, archivedAt: Instant): Int

    @Query("DELETE FROM checklist_item WHERE id = :id")
    suspend fun delete(id: UUID): Int

    @Query("SELECT * FROM checklist_item WHERE id = :id")
    fun checklistItem(id: UUID): Flow<LocalChecklistItem?>

    @Query("SELECT * FROM checklist_item WHERE archivedAt IS NULL ORDER BY createdAt, title")
    fun activeChecklistItems(): Flow<List<LocalChecklistItem>>

    @Transaction
    @Query("SELECT * FROM checklist_item WHERE archivedAt IS NULL ORDER BY createdAt, title")
    fun activeChecklistItemsWithCompletions(): Flow<List<LocalChecklistItemWithCompletions>>

    @Query("SELECT EXISTS(SELECT 1 FROM checklist_item WHERE id = :id)")
    suspend fun exists(id: UUID): Boolean

    /** Ignores a Completion the Task already has for that day: the key allows one per day. */
    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertCompletionRow(completion: LocalChecklistItemCompletion)

    /** Returns false, writing nothing, when no Task has the Completion's id. */
    @Transaction
    suspend fun insertCompletion(completion: LocalChecklistItemCompletion): Boolean {
        if (!exists(completion.checklistItemId)) return false
        insertCompletionRow(completion)
        return true
    }

    @Query("DELETE FROM checklist_item_completion WHERE checklistItemId = :checklistItemId AND day = :day")
    suspend fun deleteCompletion(checklistItemId: UUID, day: LocalDate): Int

    /**
     * Completes the Task on [day] if it isn't, else clears that day's Completion: one transaction, so two quick
     * toggles can't both read "not completed" and both insert. Null when no Task has [checklistItemId].
     */
    @Transaction
    suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate): Boolean? {
        if (!exists(checklistItemId)) return null
        if (deleteCompletion(checklistItemId, day) > 0) return false
        insertCompletionRow(LocalChecklistItemCompletion(checklistItemId = checklistItemId, day = day))
        return true
    }

    @Query(
        "SELECT * FROM checklist_item_completion " +
            "WHERE checklistItemId = :checklistItemId AND day >= :from AND day < :to ORDER BY day",
    )
    fun completions(checklistItemId: UUID, from: LocalDate, to: LocalDate): Flow<List<LocalChecklistItemCompletion>>
}
