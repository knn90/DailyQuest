import Testing
import Foundation
import Core
@testable import Today
import CoreTestSupport

@Suite("WeekdaySummaryFormatter")
struct WeekdaySummaryFormatterTests {
    @Test("summarizes multiple weekdays in week order")
    func multipleWeekdaysInOrder() {
        let summary = WeekdaySummaryFormatter.string(for: .weekdays([.thursday, .monday]), calendar: calendar)

        #expect(summary == "Mon, Thu")
    }

    @Test("summarizes a single weekday")
    func singleWeekday() {
        let summary = WeekdaySummaryFormatter.string(for: .weekdays([.saturday]), calendar: calendar)

        #expect(summary == "Sat")
    }

    @Test("daily falls back to an every-day summary")
    func dailyFallback() {
        let summary = WeekdaySummaryFormatter.string(for: .everyDay, calendar: calendar)

        #expect(summary == "Every day")
    }

    // MARK: - Helpers

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }
}
