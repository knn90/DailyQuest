import Testing
import Foundation
@testable import Core

@Suite("Schedule")
struct ScheduleTests {
    @Test("every 3 days is scheduled on Start day and every third day after it")
    func everyNDaysAfterStartDay() {
        let sut = makeSUT(every: 3, .day, from: CalendarDay(year: 2024, month: 1, day: 10))

        #expect(scheduledDays(sut, from: date(2024, 1, 10), through: date(2024, 1, 20)) == [10, 13, 16, 19])
    }

    @Test("every 3 days is not scheduled before Start day, even on the pattern")
    func everyNDaysBeforeStartDay() {
        let sut = makeSUT(every: 3, .day, from: CalendarDay(year: 2024, month: 1, day: 10))

        #expect(scheduledDays(sut, from: date(2024, 1, 1), through: date(2024, 1, 9)) == [])
    }

    @Test("every 3 days: the next occurrence before Start day is Start day")
    func everyNDaysNextOccurrenceBeforeStartDay() {
        let sut = makeSUT(every: 3, .day, from: CalendarDay(year: 2024, month: 1, day: 10))

        #expect(sut.nextOccurrence(onOrAfter: date(2024, 1, 2), calendar: calendar) == date(2024, 1, 10))
    }

    @Test("every 3 days: the next occurrence after Start day is the day itself or the next repeat")
    func everyNDaysNextOccurrenceAfterStartDay() {
        let sut = makeSUT(every: 3, .day, from: CalendarDay(year: 2024, month: 1, day: 10))

        #expect(sut.nextOccurrence(onOrAfter: date(2024, 1, 13), calendar: calendar) == date(2024, 1, 13))
        #expect(sut.nextOccurrence(onOrAfter: date(2024, 1, 14), calendar: calendar) == date(2024, 1, 16))
        #expect(sut.nextOccurrence(onOrAfter: date(2024, 2, 1).addingTimeInterval(3600), calendar: calendar) == date(2024, 2, 3))
    }

    @Test("every 2 weeks on Tue and Thu from a Wednesday: the on-week is the 7 days from Start day")
    func everyNWeeksOnWeekIsSevenDaysFromStartDay() {
        let sut = makeSUT(every: 2, .week([.tuesday, .thursday]), from: CalendarDay(year: 2024, month: 1, day: 3))

        #expect(scheduledDays(sut, from: date(2024, 1, 1), through: date(2024, 1, 31)) == [4, 9, 18, 23])
    }

    @Test("every 2 weeks ignores the region's first weekday", arguments: [1, 2, 7])
    func everyNWeeksIgnoresFirstWeekday(firstWeekday: Int) {
        var calendar = calendar
        calendar.firstWeekday = firstWeekday
        let sut = makeSUT(every: 2, .week([.tuesday, .thursday]), from: CalendarDay(year: 2024, month: 1, day: 3))

        #expect(scheduledDays(sut, from: date(2024, 1, 1), through: date(2024, 1, 31), calendar: calendar) == [4, 9, 18, 23])
    }

    @Test("every 2 weeks: the next occurrence before Start day is the first weekday from Start day")
    func everyNWeeksNextOccurrenceBeforeStartDay() {
        let sut = makeSUT(every: 2, .week([.tuesday, .thursday]), from: CalendarDay(year: 2024, month: 1, day: 3))

        #expect(sut.nextOccurrence(onOrAfter: date(2024, 1, 1), calendar: calendar) == date(2024, 1, 4))
    }

    @Test("every 2 weeks: the next occurrence from an off-week is in the next on-week")
    func everyNWeeksNextOccurrenceFromOffWeek() {
        let sut = makeSUT(every: 2, .week([.tuesday, .thursday]), from: CalendarDay(year: 2024, month: 1, day: 3))

        #expect(sut.nextOccurrence(onOrAfter: date(2024, 1, 9), calendar: calendar) == date(2024, 1, 9))
        #expect(sut.nextOccurrence(onOrAfter: date(2024, 1, 10), calendar: calendar) == date(2024, 1, 18))
    }

    @Test("a weekly Schedule with no weekdays has no next occurrence")
    func everyNWeeksWithoutWeekdays() {
        let sut = makeSUT(every: 1, .week([]), from: CalendarDay(year: 2024, month: 1, day: 3))

        #expect(sut.nextOccurrence(onOrAfter: date(2024, 1, 1), calendar: calendar) == nil)
    }

    @Test("every month from Jan 31 clamps to each month's last day, computed from Start day each time")
    func everyNMonthsClampsFromStartDay() {
        let sut = makeSUT(every: 1, .month, from: CalendarDay(year: 2023, month: 1, day: 31))

        #expect(scheduledDates(sut, from: date(2023, 1, 1), through: date(2023, 4, 30))
            == [date(2023, 1, 31), date(2023, 2, 28), date(2023, 3, 31), date(2023, 4, 30)])
    }

    @Test("every 2 months is scheduled every other month on Start day's day, never before Start day")
    func everyNMonthsSkipsMonths() {
        let sut = makeSUT(every: 2, .month, from: CalendarDay(year: 2024, month: 1, day: 31))

        #expect(scheduledDates(sut, from: date(2023, 11, 1), through: date(2024, 5, 31))
            == [date(2024, 1, 31), date(2024, 3, 31), date(2024, 5, 31)])
    }

    @Test("every 2 months: the next occurrence before Start day is Start day")
    func everyNMonthsNextOccurrenceBeforeStartDay() {
        let sut = makeSUT(every: 2, .month, from: CalendarDay(year: 2024, month: 1, day: 31))

        #expect(sut.nextOccurrence(onOrAfter: date(2023, 12, 31), calendar: calendar) == date(2024, 1, 31))
    }

    @Test("every 2 months: the next occurrence after Start day is the next clamped repeat")
    func everyNMonthsNextOccurrenceAfterStartDay() {
        let sut = makeSUT(every: 1, .month, from: CalendarDay(year: 2023, month: 1, day: 31))
        let everyOther = makeSUT(every: 2, .month, from: CalendarDay(year: 2024, month: 1, day: 31))

        #expect(sut.nextOccurrence(onOrAfter: date(2023, 2, 1), calendar: calendar) == date(2023, 2, 28))
        #expect(sut.nextOccurrence(onOrAfter: date(2023, 3, 1), calendar: calendar) == date(2023, 3, 31))
        #expect(everyOther.nextOccurrence(onOrAfter: date(2024, 2, 10), calendar: calendar) == date(2024, 3, 31))
        #expect(everyOther.nextOccurrence(onOrAfter: date(2024, 3, 31), calendar: calendar) == date(2024, 3, 31))
    }

    @Test("every year from Feb 29 falls on Feb 28 in non-leap years")
    func everyNYearsFromLeapDay() {
        let sut = makeSUT(every: 1, .year, from: CalendarDay(year: 2024, month: 2, day: 29))

        #expect(scheduledDates(sut, from: date(2023, 1, 1), through: date(2028, 12, 31))
            == [date(2024, 2, 29), date(2025, 2, 28), date(2026, 2, 28), date(2027, 2, 28), date(2028, 2, 29)])
    }

    @Test("every 2 years is scheduled every other year on Start day's month and day, never before Start day")
    func everyNYearsSkipsYears() {
        let sut = makeSUT(every: 2, .year, from: CalendarDay(year: 2024, month: 3, day: 15))

        #expect(scheduledDates(sut, from: date(2022, 1, 1), through: date(2026, 12, 31))
            == [date(2024, 3, 15), date(2026, 3, 15)])
    }

    @Test("every 2 years: the next occurrence before Start day is Start day")
    func everyNYearsNextOccurrenceBeforeStartDay() {
        let sut = makeSUT(every: 2, .year, from: CalendarDay(year: 2024, month: 3, day: 15))

        #expect(sut.nextOccurrence(onOrAfter: date(2022, 3, 15), calendar: calendar) == date(2024, 3, 15))
    }

    @Test("every N years: the next occurrence after Start day is the next repeat")
    func everyNYearsNextOccurrenceAfterStartDay() {
        let everyOther = makeSUT(every: 2, .year, from: CalendarDay(year: 2024, month: 3, day: 15))
        let leapDay = makeSUT(every: 1, .year, from: CalendarDay(year: 2024, month: 2, day: 29))

        #expect(everyOther.nextOccurrence(onOrAfter: date(2024, 3, 16), calendar: calendar) == date(2026, 3, 15))
        #expect(everyOther.nextOccurrence(onOrAfter: date(2026, 1, 1), calendar: calendar) == date(2026, 3, 15))
        #expect(leapDay.nextOccurrence(onOrAfter: date(2025, 3, 1), calendar: calendar) == date(2026, 2, 28))
    }

    @Test("Start day is a calendar day, so it follows the device's time zone")
    func startDayFollowsTimeZone() {
        let sut = makeSUT(every: 1, .day, from: CalendarDay(year: 2024, month: 1, day: 10))
        let instant = date(2024, 1, 9).addingTimeInterval(20 * 3600) // Jan 9 20:00 UTC, Jan 10 05:00 in Tokyo
        var tokyo = calendar
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!

        #expect(!sut.isScheduled(on: instant, calendar: calendar))
        #expect(sut.isScheduled(on: instant, calendar: tokyo))
        #expect(sut.nextOccurrence(onOrAfter: instant, calendar: tokyo) == tokyo.startOfDay(for: instant))
    }

    @Test("before today the pattern extends back past Start day; from today Start day gates")
    func historyExtendsPastStartDay() {
        let sut = makeSUT(every: 2, .day, from: CalendarDay(year: 2024, month: 1, day: 10))
        let today = date(2024, 1, 6)
        let createdAt = date(2024, 1, 1)

        #expect(sut.isScheduled(on: date(2024, 1, 4), asOf: today, createdAt: createdAt, calendar: calendar))
        #expect(!sut.isScheduled(on: date(2024, 1, 5), asOf: today, createdAt: createdAt, calendar: calendar))
        #expect(!sut.isScheduled(on: today, asOf: today, createdAt: createdAt, calendar: calendar))
        #expect(!sut.isScheduled(on: date(2024, 1, 8), asOf: today, createdAt: createdAt, calendar: calendar))
        #expect(sut.isScheduled(on: date(2024, 1, 10), asOf: today, createdAt: createdAt, calendar: calendar))
    }

    @Test("history never reaches before the created day")
    func historyStopsAtCreatedDay() {
        let sut = makeSUT(every: 1, .day, from: CalendarDay(year: 2024, month: 1, day: 10))
        let today = date(2024, 1, 6)
        let createdAt = date(2024, 1, 3).addingTimeInterval(3600 * 20)

        #expect(!sut.isScheduled(on: date(2024, 1, 2), asOf: today, createdAt: createdAt, calendar: calendar))
        #expect(sut.isScheduled(on: date(2024, 1, 3), asOf: today, createdAt: createdAt, calendar: calendar))
    }

    // MARK: - Helpers

    private func makeSUT(every interval: Int, _ unit: Schedule.Unit, from startDay: CalendarDay) -> Schedule {
        Schedule(every: interval, unit, from: startDay)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func scheduledDates(_ sut: Schedule, from: Date, through: Date) -> [Date] {
        var dates: [Date] = []
        var day = from
        while day <= through {
            if sut.isScheduled(on: day, calendar: calendar) {
                dates.append(day)
            }
            day = day.addingDays(1, in: calendar)
        }
        return dates
    }

    private func scheduledDays(_ sut: Schedule, from: Date, through: Date, calendar: Calendar? = nil) -> [Int] {
        let calendar = calendar ?? self.calendar
        var days: [Int] = []
        var day = from
        while day <= through {
            if sut.isScheduled(on: day, calendar: calendar) {
                days.append(calendar.component(.day, from: day))
            }
            day = day.addingDays(1, in: calendar)
        }
        return days
    }
}
