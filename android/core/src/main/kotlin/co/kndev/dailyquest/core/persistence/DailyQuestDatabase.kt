package co.kndev.dailyquest.core.persistence

import androidx.room3.ColumnTypeConverters
import androidx.room3.Database
import androidx.room3.RoomDatabase

@Database(entities = [LocalChecklistItem::class, LocalChecklistItemCompletion::class], version = 1, exportSchema = true)
@ColumnTypeConverters(LocalChecklistItemConverters::class)
internal abstract class DailyQuestDatabase : RoomDatabase() {
    abstract fun checklistItemDao(): ChecklistItemDao
}
