import Testing
import Foundation
import Core
@testable import Today

@Suite("WeekdaySummaryFormatter")
struct WeekdaySummaryFormatterTests {
    @Test("summarizes multiple weekdays in week order")
    func multipleWeekdaysInOrder() {
        let summary = WeekdaySummaryFormatter.string(for: .weekdays([.thursday, .monday]), calendar: calendar)
        #expect(summary == "Mon, Thu")
    }

    @Test("summarizes a single weekday")
    func singleWeekday() {
        #expect(WeekdaySummaryFormatter.string(for: .weekdays([.saturday]), calendar: calendar) == "Sat")
    }

    @Test("daily falls back to an every-day summary")
    func dailyFallback() {
        #expect(WeekdaySummaryFormatter.string(for: .daily, calendar: calendar) == "Every day")
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }
}
