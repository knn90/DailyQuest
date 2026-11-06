import Foundation

public extension Schedule {
    /// Whether the Task is Due on `day`: never before Start day, then on each repeat.
    func isScheduled(on day: Date, calendar: Calendar = .current) -> Bool {
        let day = CalendarDay(day, calendar: calendar)
        return day >= startDay && repeats(on: day)
    }

    /// Whether `day` counts as scheduled for Streak, Best streak and Heatmap, seen from `today`. Start
    /// day gates only today and later; before today the pattern extends back past it, so moving
    /// Start day ahead keeps the Streak. Callers still stop at the day the Task was created.
    func isScheduled(on day: Date, asOf today: Date, calendar: Calendar = .current) -> Bool {
        let day = CalendarDay(day, calendar: calendar)
        return (day < CalendarDay(today, calendar: calendar) || day >= startDay) && repeats(on: day)
    }

    /// The first day on or after `day` the Task is Due, as the start of that day; `nil` for a weekly
    /// Schedule with no weekdays.
    func nextOccurrence(onOrAfter day: Date, calendar: Calendar = .current) -> Date? {
        let from = max(CalendarDay(day, calendar: calendar), startDay)
        let next: CalendarDay?
        switch unit {
        case .day:
            next = from.adding(days: Self.distanceToNextMultiple(startDay.days(to: from), of: interval))
        case .week:
            // Every weekday comes round within the next on-week.
            next = (0..<(7 * interval)).lazy.map { from.adding(days: $0) }.first(where: repeats(on:))
        case .month:
            next = nextRepeat(onOrAfter: from, everyMonths: interval)
        case .year:
            next = nextRepeat(onOrAfter: from, everyMonths: 12 * interval)
        }
        return next?.date(in: calendar)
    }

    /// Whether `day` is a repeat of the pattern, extended back past Start day as well.
    private func repeats(on day: CalendarDay) -> Bool {
        switch unit {
        case .day:
            return startDay.days(to: day).isMultiple(of: interval)
        case .week(let weekdays):
            // Weeks run for 7 days from Start day, whatever the region's first weekday.
            let week = Int((Double(startDay.days(to: day)) / 7).rounded(.down))
            return week.isMultiple(of: interval) && weekdays.contains(day.weekday)
        case .month:
            return repeats(on: day, everyMonths: interval)
        case .year:
            return repeats(on: day, everyMonths: 12 * interval)
        }
    }

    /// Repeats step `step` months from Start day, each one clamped to its month's last day.
    private func repeats(on day: CalendarDay, everyMonths step: Int) -> Bool {
        let months = startDay.months(to: day)
        return months.isMultiple(of: step) && day == startDay.adding(months: months)
    }

    private func nextRepeat(onOrAfter day: CalendarDay, everyMonths step: Int) -> CalendarDay {
        var months = startDay.months(to: day)
        months += Self.distanceToNextMultiple(months, of: step)
        let candidate = startDay.adding(months: months)
        return candidate >= day ? candidate : startDay.adding(months: months + step)
    }

    /// How far `value` is below the next multiple of `step`, 0 when it is one.
    private static func distanceToNextMultiple(_ value: Int, of step: Int) -> Int {
        let remainder = value % step
        return remainder == 0 ? 0 : step - remainder
    }
}
