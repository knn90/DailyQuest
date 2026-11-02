import Foundation

public extension Schedule {
    /// Whether the task is due on `day` under this schedule. Daily is always due; weekday
    /// schedules match the day's `Calendar.weekday` against the selected `Weekday` raw values.
    func isScheduled(on day: Date, calendar: Calendar = .current) -> Bool {
        switch self {
        case .daily:
            return true
        case .weekdays(let days):
            let weekday = calendar.component(.weekday, from: day)
            return days.contains { $0.rawValue == weekday }
        case .interval(let interval):
            return interval.occurs(on: day, calendar: calendar)
        }
    }
}
