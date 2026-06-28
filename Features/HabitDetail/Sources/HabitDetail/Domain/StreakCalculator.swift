import Core
import Foundation

/// Pure streak math over a set of completed days. Unscheduled days are transparent (they neither
/// count nor break a run), so weekday-only habits streak naturally across weekends.
public struct StreakCalculator {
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
            if isScheduled(schedule, on: day, calendar: calendar) {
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

    /// Longest run of consecutive scheduled days completed over the habit's history.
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
            if isScheduled(schedule, on: day, calendar: calendar) {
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

    private func isScheduled(_ schedule: Schedule, on day: Date, calendar: Calendar) -> Bool {
        switch schedule {
        case .daily:
            return true
        case .weekdays(let days):
            let weekday = calendar.component(.weekday, from: day)
            return days.contains { $0.rawValue == weekday }
        }
    }
}
