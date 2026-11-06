import Core

/// The two Schedules the editor offers, from a Start day before every test date, so the Task's
/// created day alone bounds its history, as before Schedules had a Start day.
extension Schedule {
    static let daily = Schedule.everyDay(from: CalendarDay(year: 1900, month: 1, day: 1))

    static func weekdays(_ days: Set<Weekday>) -> Schedule {
        .weekdays(days, from: CalendarDay(year: 1900, month: 1, day: 1))
    }
}
