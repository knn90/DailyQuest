import Core
import Foundation

/// Formats a task's raw `Schedule` into a short summary for the off-schedule row
/// (e.g. `Mon, Thu` or `Every 3 weeks`). View-side, matching how the cue time is formatted at the
/// point of display.
enum ScheduleSummaryFormatter {
    static func string(for schedule: Schedule, calendar: Calendar = .current) -> String {
        switch schedule {
        case .daily:
            // Unreachable for an off-schedule task (a daily task is due every day); handled defensively.
            return "Every day"
        case .weekdays(let days):
            let symbols = calendar.shortWeekdaySymbols // index 0 = Sunday, matching Weekday.rawValue - 1
            return days
                .sorted { $0.rawValue < $1.rawValue }
                .map { symbols[$0.rawValue - 1] }
                .joined(separator: ", ")
        case .interval(let interval):
            return interval.summary
        }
    }
}
