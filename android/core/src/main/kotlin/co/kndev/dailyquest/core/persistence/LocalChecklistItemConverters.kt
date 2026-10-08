package co.kndev.dailyquest.core.persistence

import androidx.room3.ColumnTypeConverter
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.util.UUID

internal class LocalChecklistItemConverters {
    @ColumnTypeConverter
    fun fromUUID(value: UUID): String = value.toString()

    @ColumnTypeConverter
    fun toUUID(value: String): UUID = UUID.fromString(value)

    @ColumnTypeConverter
    fun fromLocalTime(value: LocalTime): String = value.toString()

    @ColumnTypeConverter
    fun toLocalTime(value: String): LocalTime = LocalTime.parse(value)

    @ColumnTypeConverter
    fun fromLocalDate(value: LocalDate): String = value.toString()

    @ColumnTypeConverter
    fun toLocalDate(value: String): LocalDate = LocalDate.parse(value)

    @ColumnTypeConverter
    fun fromInstant(value: Instant): Long = value.toEpochMilli()

    @ColumnTypeConverter
    fun toInstant(value: Long): Instant = Instant.ofEpochMilli(value)
}
