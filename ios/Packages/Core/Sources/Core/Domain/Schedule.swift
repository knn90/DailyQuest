import Foundation

public struct Schedule: Equatable, Sendable {
    public enum Unit: Equatable, Sendable {
        case day
        case week(Set<Weekday>)
        case month
        case year
    }

    private static let intervals = 1...99

    public let interval: Int
    public let unit: Unit
    public let startDay: CalendarDay

    public init(every interval: Int, _ unit: Unit, from startDay: CalendarDay) {
        self.interval = min(max(interval, Self.intervals.lowerBound), Self.intervals.upperBound)
        self.unit = unit
        self.startDay = startDay
    }

    public static func everyDay(from startDay: CalendarDay) -> Schedule {
        Schedule(every: 1, .day, from: startDay)
    }

    public static func weekdays(_ days: Set<Weekday>, from startDay: CalendarDay) -> Schedule {
        Schedule(every: 1, .week(days), from: startDay)
    }

    public var isEveryDay: Bool { interval == 1 && unit == .day }

    public var weekdays: Set<Weekday> {
        if case .week(let days) = unit { return days }
        return []
    }
}
