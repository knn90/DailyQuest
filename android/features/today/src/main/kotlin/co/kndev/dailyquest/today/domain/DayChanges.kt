package co.kndev.dailyquest.today.domain

import kotlinx.coroutines.flow.Flow

/** The calendar date changing while the app runs: at midnight, or when the clock or time zone moves it. */
interface DayChanges {
    /** Emits on each possible change; it may emit when the date stayed the same, so readers compare days. */
    fun stream(): Flow<Unit>
}
