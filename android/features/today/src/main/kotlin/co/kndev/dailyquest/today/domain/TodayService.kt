package co.kndev.dailyquest.today.domain

import kotlinx.coroutines.flow.Flow

interface TodayService {
    /** Today's Tasks, pushed again whenever the stored Tasks change. */
    fun todaysSnapshot(): Flow<TodaySnapshot>
}
