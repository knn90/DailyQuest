import Core

extension Schedule {
    static let daily = Schedule.everyDay(from: CalendarDay(year: 1900, month: 1, day: 1))

    static func weekdays(_ days: Set<Weekday>) -> Schedule {
        .weekdays(days, from: CalendarDay(year: 1900, month: 1, day: 1))
    }
}
