import Testing
import Foundation
import Core
@testable import Today

@Suite("ScheduleSummaryFormatter")
struct ScheduleSummaryFormatterTests {
    @Test("an interval reads as its repeat")
    func intervalSummary() {
        let interval = ScheduleInterval(count: 6, unit: .month, startDay: DateComponents(year: 2024, month: 1, day: 1))

        let summary = ScheduleSummaryFormatter.string(for: .interval(interval))

        #expect(summary == "Every 6 months")
    }

    @Test("summarizes multiple weekdays in week order")
    func multipleWeekdaysInOrder() {
        let summary = ScheduleSummaryFormatter.string(for: .weekdays([.thursday, .monday]), calendar: calendar)

        #expect(summary == "Mon, Thu")
    }

    @Test("summarizes a single weekday")
    func singleWeekday() {
        let summary = ScheduleSummaryFormatter.string(for: .weekdays([.saturday]), calendar: calendar)

        #expect(summary == "Sat")
    }

    @Test("daily falls back to an every-day summary")
    func dailyFallback() {
        let summary = ScheduleSummaryFormatter.string(for: .daily, calendar: calendar)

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
