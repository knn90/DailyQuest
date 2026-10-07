package co.kndev.dailyquest.core.persistence

import androidx.room3.Dao
import androidx.room3.Insert
import androidx.room3.Query
import androidx.room3.Update
import java.time.Instant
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
}
