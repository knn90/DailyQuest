import Foundation

public extension Schedule {
    func isScheduled(on day: Date, calendar: Calendar = .current) -> Bool {
        let day = CalendarDay(day, calendar: calendar)
        return day >= startDay && repeats(on: day)
    }

    func isScheduled(on day: Date, asOf today: Date, createdAt: Date, calendar: Calendar = .current) -> Bool {
        let day = CalendarDay(day, calendar: calendar)
        guard day >= CalendarDay(createdAt, calendar: calendar) else { return false }
        return (day < CalendarDay(today, calendar: calendar) || day >= startDay) && repeats(on: day)
    }

    func nextOccurrence(onOrAfter day: Date, calendar: Calendar = .current) -> Date? {
        let from = max(CalendarDay(day, calendar: calendar), startDay)
        let next: CalendarDay?
        switch unit {
        case .day:
            next = from.adding(days: Self.distanceToNextMultiple(startDay.days(to: from), of: interval))
        case .week:
            next = (0..<(7 * interval)).lazy.map { from.adding(days: $0) }.first(where: repeats(on:))
        case .month, .year:
            next = nextRepeat(onOrAfter: from, everyMonths: monthsBetweenRepeats)
        }
        return next?.date(in: calendar)
    }

    private func repeats(on day: CalendarDay) -> Bool {
        switch unit {
        case .day:
            return startDay.days(to: day).isMultiple(of: interval)
        case .week(let weekdays):
            let week = Int((Double(startDay.days(to: day)) / 7).rounded(.down))
            return week.isMultiple(of: interval) && weekdays.contains(day.weekday)
        case .month, .year:
            return repeats(on: day, everyMonths: monthsBetweenRepeats)
        }
    }

    private var monthsBetweenRepeats: Int {
        unit == .year ? 12 * interval : interval
    }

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

    private static func distanceToNextMultiple(_ value: Int, of step: Int) -> Int {
        let remainder = value % step
        return remainder == 0 ? 0 : step - remainder
    }
}
