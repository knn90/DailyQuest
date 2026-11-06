import Testing
import Foundation
@testable import Core

@Suite("StreakCalculator")
struct StreakCalculatorTests {
    @Test("empty history has no streak")
    func emptyHistory() {
        let sut = makeSUT()

        let current = sut.currentStreak(completedDays: [], schedule: .daily, asOf: day(4), createdAt: day(0), calendar: calendar)
        let best = sut.bestStreak(completedDays: [], schedule: .daily, asOf: day(4), createdAt: day(0), calendar: calendar)

        #expect(current == 0)
        #expect(best == 0)
    }

    @Test("daily: counts consecutive completed days up to today")
    func dailyConsecutive() {
        let sut = makeSUT()
        let done: Set<Date> = [day(2), day(3), day(4)]

        let current = sut.currentStreak(completedDays: done, schedule: .daily, asOf: day(4), createdAt: day(0), calendar: calendar)

        #expect(current == 3)
    }

    @Test("an incomplete today does not break the running streak")
    func incompleteTodayKeepsStreak() {
        let sut = makeSUT()
        let done: Set<Date> = [day(2), day(3)]

        let current = sut.currentStreak(completedDays: done, schedule: .daily, asOf: day(4), createdAt: day(0), calendar: calendar)

        #expect(current == 2)
    }

    @Test("daily: a missed scheduled day breaks the streak")
    func missedDailyBreaks() {
        let sut = makeSUT()
        // day 4 done, day 3 missed → only today counts
        let done: Set<Date> = [day(2), day(4)]

        let current = sut.currentStreak(completedDays: done, schedule: .daily, asOf: day(4), createdAt: day(0), calendar: calendar)

        #expect(current == 1)
    }

    @Test("weekday-only: unscheduled days between scheduled days don't break the streak")
    func weekdayUnscheduledGap() {
        let sut = makeSUT()
        // Mon/Wed/Fri schedule completed on Mon(0), Wed(2), Fri(4); Tue/Thu unscheduled.
        let done: Set<Date> = [day(0), day(2), day(4)]
        let schedule = Schedule.weekdays([.monday, .wednesday, .friday])

        let current = sut.currentStreak(completedDays: done, schedule: schedule, asOf: day(4), createdAt: day(0), calendar: calendar)

        #expect(current == 3)
    }

    @Test("weekday-only: streak continues across the weekend gap")
    func weekdayWeekendGap() {
        let sut = makeSUT()
        // Mon–Fri schedule, created Fri(4); completed Fri(4) and the next Mon(7). Sat/Sun unscheduled.
        let done: Set<Date> = [day(4), day(7)]
        let schedule = Schedule.weekdays([.monday, .tuesday, .wednesday, .thursday, .friday])

        let current = sut.currentStreak(completedDays: done, schedule: schedule, asOf: day(7), createdAt: day(4), calendar: calendar)

        #expect(current == 2)
    }

    @Test("weekday-only evaluated on an unscheduled day still counts prior scheduled completions")
    func weekdayOnUnscheduledDay() {
        let sut = makeSUT()
        // Mon/Wed/Fri task evaluated on Thursday(3, unscheduled); completed Mon(0), Wed(2).
        let done: Set<Date> = [day(0), day(2)]
        let schedule = Schedule.weekdays([.monday, .wednesday, .friday])

        let current = sut.currentStreak(completedDays: done, schedule: schedule, asOf: day(3), createdAt: day(0), calendar: calendar)

        #expect(current == 2)
    }

    @Test("bestStreak returns the longest historical run, independent of the current streak")
    func bestStreakLongestRun() {
        let sut = makeSUT()
        // daily, created day(0), asOf day(7). Runs: [0,1,2]=3, [4]=1, [6,7]=2.
        let done: Set<Date> = [day(0), day(1), day(2), day(4), day(6), day(7)]

        let best = sut.bestStreak(completedDays: done, schedule: .daily, asOf: day(7), createdAt: day(0), calendar: calendar)
        let current = sut.currentStreak(completedDays: done, schedule: .daily, asOf: day(7), createdAt: day(0), calendar: calendar)

        #expect(best == 3)
        #expect(current == 2)
    }

    @Test("bestStreak counts a weekday-only schedule across the weekend gap, breaking on a missed scheduled day")
    func bestStreakWeekdayOnly() {
        let sut = makeSUT()
        // Mon/Wed/Fri schedule. Completed wk1 Mon(0),Wed(2),Fri(4); skip wk2 Mon(7); Wed(9),Fri(11).
        let schedule = Schedule.weekdays([.monday, .wednesday, .friday])
        let done: Set<Date> = [day(0), day(2), day(4), day(9), day(11)]

        let best = sut.bestStreak(completedDays: done, schedule: schedule, asOf: day(11), createdAt: day(0), calendar: calendar)
        let current = sut.currentStreak(completedDays: done, schedule: schedule, asOf: day(11), createdAt: day(0), calendar: calendar)

        // Runs over scheduled days: [Mon0,Wed2,Fri4]=3, then Mon7 missed → break, [Wed9,Fri11]=2.
        #expect(best == 3)
        #expect(current == 2)
    }

    @Test("bestStreak includes the current run when it is the longest")
    func bestStreakEqualsCurrentWhenTrailingRunLongest() {
        let sut = makeSUT()
        // daily, created day(0), asOf day(4). Miss day0; complete day1..4 → trailing run of 4 is best.
        let done: Set<Date> = [day(1), day(2), day(3), day(4)]

        let best = sut.bestStreak(completedDays: done, schedule: .daily, asOf: day(4), createdAt: day(0), calendar: calendar)
        let current = sut.currentStreak(completedDays: done, schedule: .daily, asOf: day(4), createdAt: day(0), calendar: calendar)

        #expect(best == 4)
        #expect(current == 4)
    }

    @Test("every 2 days: days between repeats neither extend nor break the Streak")
    func everyNDaysSkipsDaysBetweenRepeats() {
        let sut = makeSUT()
        let done: Set<Date> = [day(0), day(2), day(4)]
        let schedule = Schedule(every: 2, .day, from: calendarDay(0))

        let current = sut.currentStreak(completedDays: done, schedule: schedule, asOf: day(5), createdAt: day(0), calendar: calendar)
        let best = sut.bestStreak(completedDays: done, schedule: schedule, asOf: day(5), createdAt: day(0), calendar: calendar)

        #expect(current == 3)
        #expect(best == 3)
    }

    @Test("moving Start day ahead keeps the current Streak: the pattern extends back past Start day")
    func startDayAheadKeepsStreak() {
        let sut = makeSUT()
        let done: Set<Date> = [day(1), day(2), day(3)]
        let schedule = Schedule.everyDay(from: calendarDay(10))

        let current = sut.currentStreak(completedDays: done, schedule: schedule, asOf: day(4), createdAt: day(0), calendar: calendar)
        let best = sut.bestStreak(completedDays: done, schedule: schedule, asOf: day(4), createdAt: day(0), calendar: calendar)

        #expect(current == 3)
        #expect(best == 3)
    }

    @Test("the pattern never extends before the Task was created")
    func historyStopsAtCreatedDay() {
        let sut = makeSUT()
        // Every 2 days from day 10 repeats on 8, 6, 4, 2, …; created day 3, so day 2 doesn't count.
        let done: Set<Date> = [day(2), day(4), day(6), day(8)]
        let schedule = Schedule(every: 2, .day, from: calendarDay(10))

        let current = sut.currentStreak(completedDays: done, schedule: schedule, asOf: day(9), createdAt: day(3), calendar: calendar)
        let best = sut.bestStreak(completedDays: done, schedule: schedule, asOf: day(9), createdAt: day(3), calendar: calendar)

        #expect(current == 3)
        #expect(best == 3)
    }

    // MARK: - Helpers

    private func makeSUT() -> StreakCalculator {
        StreakCalculator()
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func calendarDay(_ offset: Int) -> CalendarDay {
        CalendarDay(day(offset), calendar: calendar)
    }

    /// 2024-01-01 00:00 UTC was a Monday; `day(4)` is the following Friday, `day(7)` the next Monday.
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}
