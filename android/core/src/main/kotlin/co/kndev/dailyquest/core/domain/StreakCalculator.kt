package co.kndev.dailyquest.core.domain

import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

/**
 * Streak maths over a set of completed days. Unscheduled days are transparent (they neither count nor break a run),
 * so weekday-only Tasks streak naturally across weekends.
 */
class StreakCalculator {
    /**
     * Consecutive scheduled days completed, counting back from [asOf]. An incomplete [asOf] (today still in progress)
     * does not break the Streak.
     */
    fun currentStreak(
        completedDays: Set<LocalDate>,
        schedule: Schedule,
        asOf: LocalDate,
        createdAt: Instant,
        zone: ZoneId,
    ): Int {
        val earliest = createdAt.atZone(zone).toLocalDate()
        var day = asOf
        var streak = 0
        while (day >= earliest) {
            if (schedule.isScheduled(on = day)) {
                if (day in completedDays) {
                    streak += 1
                } else if (day != asOf) {
                    break
                }
            }
            day = day.minusDays(1)
        }
        return streak
    }

    /** Longest run of consecutive scheduled days completed over the Task's history. */
    fun bestStreak(
        completedDays: Set<LocalDate>,
        schedule: Schedule,
        asOf: LocalDate,
        createdAt: Instant,
        zone: ZoneId,
    ): Int {
        var day = createdAt.atZone(zone).toLocalDate()
        var best = 0
        var run = 0
        while (day <= asOf) {
            if (schedule.isScheduled(on = day)) {
                if (day in completedDays) {
                    run += 1
                    best = maxOf(best, run)
                } else {
                    run = 0
                }
            }
            day = day.plusDays(1)
        }
        return best
    }
}
