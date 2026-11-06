import Foundation

/// Pure streak math over a set of completed days, under the current Schedule across the whole
/// history from the created day. Unscheduled days are transparent (they neither
/// count nor break a run), so weekday-only tasks streak naturally across weekends.
public struct StreakCalculator: Sendable {
    public init() {}

    /// Consecutive scheduled days completed, counting back from `asOf`. An incomplete `asOf`
    /// (today still in progress) does not break the streak.
    public func currentStreak(
        completedDays: Set<Date>,
        schedule: Schedule,
        asOf: Date,
        createdAt: Date,
        calendar: Calendar = .current
    ) -> Int {
        let earliest = calendar.startOfDay(for: createdAt)
        let today = calendar.startOfDay(for: asOf)
        var day = today
        var streak = 0
        while day >= earliest {
            if schedule.isScheduled(on: day, asOf: asOf, calendar: calendar) {
                if completedDays.contains(day) {
                    streak += 1
                } else if day != today {
                    break
                }
            }
            day = day.addingDays(-1, in: calendar)
        }
        return streak
    }

    /// Longest run of consecutive scheduled days completed over the task's history.
    public func bestStreak(
        completedDays: Set<Date>,
        schedule: Schedule,
        asOf: Date,
        createdAt: Date,
        calendar: Calendar = .current
    ) -> Int {
        let end = calendar.startOfDay(for: asOf)
        var day = calendar.startOfDay(for: createdAt)
        var best = 0
        var run = 0
        while day <= end {
            if schedule.isScheduled(on: day, asOf: asOf, calendar: calendar) {
                if completedDays.contains(day) {
                    run += 1
                    best = max(best, run)
                } else {
                    run = 0
                }
            }
            day = day.addingDays(1, in: calendar)
        }
        return best
    }
}
