import Core

public extension Schedule {
    static let everyDay = Schedule.everyDay(from: .longAgo)

    static func weekdays(_ days: Set<Weekday>) -> Schedule {
        .weekdays(days, from: .longAgo)
    }
}

private extension CalendarDay {
    static let longAgo = CalendarDay(year: 1900, month: 1, day: 1)
}
