import Core
import Foundation

/// Formats a task's raw `Schedule` into a short weekday summary for the off-schedule row
/// (e.g. `Mon, Thu`). View-side, matching how the cue time is formatted at the point of display —
/// there is no shared weekday-summary formatter elsewhere.
enum WeekdaySummaryFormatter {
    static func string(for schedule: Schedule, calendar: Calendar = .current) -> String {
        switch schedule.unit {
        case .day, .month, .year:
            // Only every day and weekdays are offered so far, and an every-day task is due every day;
            // handled defensively.
            return "Every day"
        case .week(let days):
            let symbols = calendar.shortWeekdaySymbols // index 0 = Sunday, matching Weekday.rawValue - 1
            return days
                .sorted { $0.rawValue < $1.rawValue }
                .map { symbols[$0.rawValue - 1] }
                .joined(separator: ", ")
        }
    }
}
