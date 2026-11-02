import Foundation
import Testing
@testable import Core

@Suite("ScheduleInterval")
struct ScheduleIntervalTests {
    @Test("every 3 weeks falls on the start day and each third week after it")
    func everyThreeWeeks() {
        let sut = makeSUT(count: 3, unit: .week, start: (2024, 1, 1))

        #expect(occurs(sut, 2024, 1, 1))
        #expect(occurs(sut, 2024, 1, 22))
        #expect(!occurs(sut, 2024, 1, 8))
        #expect(!occurs(sut, 2024, 1, 15))
        #expect(!occurs(sut, 2024, 1, 23))
    }

    @Test("every 6 months falls on the same day of the month")
    func everySixMonths() {
        let sut = makeSUT(count: 6, unit: .month, start: (2024, 3, 15))

        #expect(occurs(sut, 2024, 9, 15))
        #expect(occurs(sut, 2025, 3, 15))
        #expect(!occurs(sut, 2024, 6, 15))
        #expect(!occurs(sut, 2024, 9, 14))
    }

    @Test("every 2 years skips the year between")
    func everyTwoYears() {
        let sut = makeSUT(count: 2, unit: .year, start: (2024, 7, 4))

        #expect(occurs(sut, 2026, 7, 4))
        #expect(!occurs(sut, 2025, 7, 4))
    }

    @Test("a month-end start clamps to shorter months and returns to the 31st")
    func monthEndClamps() {
        let sut = makeSUT(count: 1, unit: .month, start: (2023, 1, 31))

        #expect(occurs(sut, 2023, 2, 28))
        #expect(occurs(sut, 2023, 3, 31))
        #expect(occurs(sut, 2023, 4, 30))
        #expect(!occurs(sut, 2023, 3, 28))
    }

    @Test("a Feb 29 start falls on Feb 28 in a non-leap year")
    func leapDayClamps() {
        let sut = makeSUT(count: 1, unit: .year, start: (2024, 2, 29))

        #expect(occurs(sut, 2025, 2, 28))
        #expect(occurs(sut, 2028, 2, 29))
        #expect(!occurs(sut, 2028, 2, 28))
    }

    @Test("nothing occurs before the start day")
    func nothingBeforeStart() {
        let sut = makeSUT(count: 1, unit: .month, start: (2024, 6, 15))

        #expect(!occurs(sut, 2024, 5, 15))
    }

    @Test("occurrences lists the next ones from the given day")
    func occurrencesFromDay() {
        let sut = makeSUT(count: 6, unit: .month, start: (2024, 1, 31))

        let found = sut.occurrences(onOrAfter: day(2024, 8, 1), limit: 2, calendar: calendar)

        #expect(found == [day(2025, 1, 31), day(2025, 7, 31)])
    }

    @Test("occurrences includes the given day")
    func occurrencesIncludesDay() {
        let sut = makeSUT(count: 2, unit: .week, start: (2024, 1, 1))

        let found = sut.occurrences(onOrAfter: day(2024, 1, 15), limit: 1, calendar: calendar)

        #expect(found == [day(2024, 1, 15)])
    }

    @Test("a start day keeps its date across time zones")
    func startDayIgnoresTimeZone() {
        let sut = makeSUT(count: 1, unit: .month, start: (2024, 1, 15))
        var tokyo = Calendar(identifier: .gregorian)
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let tokyoDay = tokyo.date(from: DateComponents(year: 2024, month: 2, day: 15))!

        #expect(sut.occurs(on: tokyoDay, calendar: tokyo))
    }

    @Test("streak counts occurrences and ignores the days between")
    func streakCountsOccurrences() {
        let sut = makeSUT(count: 1, unit: .month, start: (2024, 1, 10))

        let streak = StreakCalculator().currentStreak(
            completedDays: [day(2024, 1, 10), day(2024, 2, 10)],
            schedule: .interval(sut),
            asOf: day(2024, 3, 5),
            createdAt: day(2024, 1, 1),
            calendar: calendar
        )

        #expect(streak == 2)
    }

    @Test("summary reads singular at one and plural above")
    func summary() {
        #expect(ScheduleInterval.summary(count: 1, unit: .month) == "Every month")
        #expect(ScheduleInterval.summary(count: 3, unit: .week) == "Every 3 weeks")
        #expect(ScheduleInterval.summary(count: 2, unit: .year) == "Every 2 years")
    }

    // MARK: - Helpers

    private func makeSUT(count: Int, unit: ScheduleInterval.Unit, start: (Int, Int, Int)) -> ScheduleInterval {
        ScheduleInterval(
            count: count,
            unit: unit,
            startDay: DateComponents(year: start.0, month: start.1, day: start.2)
        )
    }

    private func occurs(_ sut: ScheduleInterval, _ year: Int, _ month: Int, _ dayOfMonth: Int) -> Bool {
        sut.occurs(on: day(year, month, dayOfMonth), calendar: calendar)
    }

    private func day(_ year: Int, _ month: Int, _ dayOfMonth: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: dayOfMonth))!
    }

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal
    }
}
