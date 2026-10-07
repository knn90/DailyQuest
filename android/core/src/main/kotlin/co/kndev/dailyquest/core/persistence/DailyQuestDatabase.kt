package co.kndev.dailyquest.core.persistence

import androidx.room3.ColumnTypeConverters
import androidx.room3.Database
import androidx.room3.RoomDatabase

@Database(entities = [LocalChecklistItem::class], version = 1, exportSchema = true)
@ColumnTypeConverters(LocalChecklistItemConverters::class)
abstract class DailyQuestDatabase : RoomDatabase() {
    internal abstract fun checklistItemDao(): ChecklistItemDao
}
