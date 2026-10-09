package co.kndev.dailyquest.today.domain

import kotlinx.coroutines.flow.Flow

/** The source of a Day rollover. */
interface DayChanges {
    /** The current day, then each new one as the date or the time zone changes. */
    fun stream(): Flow<CurrentDay>
}
