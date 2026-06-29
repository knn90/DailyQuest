import Testing
import Foundation
import Core
@testable import HabitDetail

@Suite("HabitDetailViewModel")
@MainActor
struct HabitDetailViewModelTests {
    // MARK: - loading / identity

    @Test("load propagates the habit's title and identity tag")
    func propagatesIdentity() async {
        let habit = makeHabit(schedule: .daily, identityTag: "Reader", createdAt: day(0))
        let sut = makeSUT(habit: habit, completions: [], now: day(4))

        await sut.load()

        #expect(sut.title == "Read")
        #expect(sut.identityTag == "Reader")
    }

    @Test("an unknown habit leaves the view model in its empty state")
    func unknownHabitEmptyState() async {
        let sut = makeSUT(habit: nil, completions: [], now: day(4))

        await sut.load()

        #expect(sut.title.isEmpty)
        #expect(sut.currentStreak == 0)
        #expect(sut.heatmapPoints.isEmpty)
    }

    // MARK: - heatmap range (≥17 weeks)

    @Test("heatmap covers at least 17 weeks of history up to today")
    func heatmapSpansSeventeenWeeks() async throws {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let sut = makeSUT(habit: habit, completions: [], now: day(4))

        await sut.load()

        #expect(sut.heatmapPoints.count >= 119)
        #expect(sut.heatmapPoints.last?.date == day(4))
        let first = try #require(sut.heatmapPoints.first).date
        let spanDays = calendar.dateComponents([.day], from: first, to: day(4)).day ?? 0
        #expect(spanDays >= 17 * 7)
    }

    @Test("heatmap starts on a week boundary")
    func heatmapAlignedToWeekStart() async throws {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let sut = makeSUT(habit: habit, completions: [], now: day(4))

        await sut.load()

        let first = try #require(sut.heatmapPoints.first).date
        #expect(calendar.component(.weekday, from: first) == calendar.firstWeekday)
    }

    @Test("days before the habit was created are not shown as missed")
    func heatmapIgnoresDaysBeforeCreation() async throws {
        // Daily habit created on day(0); the window starts ~17 weeks earlier.
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let sut = makeSUT(habit: habit, completions: [], now: day(4))

        await sut.load()

        // The earliest point predates creation: for a daily habit it would otherwise be "scheduled".
        let first = try #require(sut.heatmapPoints.first)
        #expect(!first.isScheduled)
        // A day on/after creation that is scheduled stays scheduled.
        let afterCreation = try #require(sut.heatmapPoints.first { $0.date == day(1) })
        #expect(afterCreation.isScheduled)
    }

    @Test("heatmap marks completed days and dims unscheduled days")
    func heatmapIntensityAndScheduling() async throws {
        let habit = makeHabit(schedule: .weekdays([.monday, .wednesday, .friday]), createdAt: day(0))
        let sut = makeSUT(habit: habit, completions: [completion(habit, day(2))], now: day(4))

        await sut.load()

        let wed = try #require(sut.heatmapPoints.first { $0.date == day(2) })
        let thu = try #require(sut.heatmapPoints.first { $0.date == day(3) })
        #expect(wed.intensity == 1)
        #expect(wed.isScheduled)
        #expect(thu.intensity == 0)
        #expect(!thu.isScheduled)
    }

    // MARK: - streaks

    @Test("current streak ignores an incomplete today; best streak is historical")
    func streaks() async {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        // Completed Mon,Tue,Wed (run of 3); Thu missed; Fri (today) not done.
        let done = [day(0), day(1), day(2)].map { completion(habit, $0) }
        let sut = makeSUT(habit: habit, completions: done, now: day(4))

        await sut.load()

        #expect(sut.currentStreak == 0) // Thu (yesterday) broke it; today incomplete
        #expect(sut.bestStreak == 3)
    }

    @Test("current streak counts back through an incomplete today")
    func currentStreakWithIncompleteToday() async {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let done = [day(2), day(3)].map { completion(habit, $0) } // Wed, Thu
        let sut = makeSUT(habit: habit, completions: done, now: day(4)) // Fri, not done

        await sut.load()

        #expect(sut.currentStreak == 2)
    }

    // MARK: - weekly %

    @Test("weekly % uses a scheduled-day denominator for weekday-only habits")
    func weeklyPercentScheduledDenominator() async {
        let habit = makeHabit(schedule: .weekdays([.monday, .tuesday, .wednesday, .thursday, .friday]), createdAt: day(0))
        // Mon–Thu done, Fri (today) not yet → 4 of 5 scheduled weekdays in the last 7 days.
        let done = [day(0), day(1), day(2), day(3)].map { completion(habit, $0) }
        let sut = makeSUT(habit: habit, completions: done, now: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == 80)
    }

    @Test("weekly % is nil when no day in the last 7 is scheduled")
    func weeklyPercentNilWhenNothingScheduled() async {
        // An empty weekday set means nothing is ever due → no denominator.
        let habit = makeHabit(schedule: .weekdays([]), createdAt: day(0))
        let sut = makeSUT(habit: habit, completions: [], now: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == nil)
    }

    // MARK: - Helpers

    private func makeSUT(habit: Habit?, completions: [HabitCompletion], now: Date) -> HabitDetailViewModel {
        let stub = StubHabitDetailService()
        stub.habitToReturn = habit
        stub.completionsToReturn = completions
        let id = habit?.id ?? UUID()
        return HabitDetailViewModel(habitId: id, service: stub, calendar: calendar, now: { now.addingTimeInterval(43_200) })
    }

    private func makeHabit(schedule: Schedule, identityTag: String? = nil, createdAt: Date, title: String = "Read") -> Habit {
        Habit(id: UUID(), title: title, identityTag: identityTag, schedule: schedule, createdAt: createdAt)
    }

    private func completion(_ habit: Habit, _ date: Date) -> HabitCompletion {
        HabitCompletion(id: UUID(), habitId: habit.id, date: date)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}

@MainActor
private final class StubHabitDetailService: HabitDetailService {
    var habitToReturn: Habit?
    var completionsToReturn: [HabitCompletion] = []

    func habit(id: UUID) async -> Habit? { habitToReturn }

    func completions(forHabitId id: UUID, from: Date, to: Date) async -> [HabitCompletion] {
        completionsToReturn
    }
}
