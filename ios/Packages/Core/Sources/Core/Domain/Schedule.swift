import Foundation

/// Which days a Task is expected: every N days, weeks, months or years, counted from a Start day.
public struct Schedule: Equatable, Sendable {
    public enum Unit: Equatable, Sendable {
        case day
        /// On these weekdays, in the on-weeks.
        case week(Set<Weekday>)
        /// On Start day's day of month.
        case month
        /// On Start day's month and day.
        case year
    }

    public static let intervals = 1...99

    /// N: how many units from one repeat to the next.
    public let interval: Int
    public let unit: Unit
    public let startDay: CalendarDay

    public init(every interval: Int, _ unit: Unit, from startDay: CalendarDay) {
        self.interval = min(max(interval, Self.intervals.lowerBound), Self.intervals.upperBound)
        self.unit = unit
        self.startDay = startDay
    }

    /// Every day: every 1 day.
    public static func everyDay(from startDay: CalendarDay) -> Schedule {
        Schedule(every: 1, .day, from: startDay)
    }

    /// The weekdays Schedule: every 1 week on `days`.
    public static func weekdays(_ days: Set<Weekday>, from startDay: CalendarDay) -> Schedule {
        Schedule(every: 1, .week(days), from: startDay)
    }

    public var isEveryDay: Bool { interval == 1 && unit == .day }

    /// The weekdays of a weekly Schedule; empty for any other unit.
    public var weekdays: Set<Weekday> {
        if case .week(let days) = unit { return days }
        return []
    }
}
