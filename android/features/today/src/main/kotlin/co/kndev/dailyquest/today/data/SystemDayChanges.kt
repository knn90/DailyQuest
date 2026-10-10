package co.kndev.dailyquest.today.data

import androidx.lifecycle.Lifecycle
import co.kndev.dailyquest.today.domain.CurrentDay
import co.kndev.dailyquest.today.domain.DayChanges
import java.time.Clock
import java.time.Duration
import java.time.ZoneId
import java.time.ZonedDateTime
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.map

/**
 * Reads the day when collected, on each return to the foreground and at each midnight while there, asking for the
 * device's time zone every time. It listens to no system broadcast, so a clock or zone change shows on the next
 * return or midnight.
 */
class SystemDayChanges(
    private val lifecycle: Lifecycle,
    private val clock: Clock,
    private val zone: () -> ZoneId,
) : DayChanges {
    @OptIn(ExperimentalCoroutinesApi::class)
    override fun stream(): Flow<CurrentDay> = lifecycle.currentStateFlow
        .map { it.isAtLeast(Lifecycle.State.STARTED) }
        .distinctUntilChanged()
        .flatMapLatest { inForeground -> if (inForeground) dayAtEachMidnight() else flowOf(now().currentDay) }
        .distinctUntilChanged()

    private fun dayAtEachMidnight(): Flow<CurrentDay> = flow {
        while (true) {
            val now = now()
            emit(now.currentDay)
            val nextMidnight = now.toLocalDate().plusDays(1).atStartOfDay(now.zone)
            delay(Duration.between(now, nextMidnight).toMillis())
        }
    }

    private fun now(): ZonedDateTime = clock.instant().atZone(zone())

    private val ZonedDateTime.currentDay get() = CurrentDay(day = toLocalDate(), zone = zone)
}
