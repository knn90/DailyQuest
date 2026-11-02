import Foundation

public enum Schedule: Equatable, Sendable {
    case daily
    case weekdays(Set<Weekday>)
    case interval(ScheduleInterval)
}
