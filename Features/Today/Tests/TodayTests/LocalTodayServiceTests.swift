import Testing
import Foundation
import Core
@testable import Today

@Suite("LocalTodayService")
struct LocalTodayServiceTests {
    // MARK: - Empty state

    @Test("returns no habits when the store is empty")
    func emptyStore() async throws {
        let store = try makeStore()
        let service = makeService(store: store, today: day(4))

        #expect(await service.todaysSnapshot().dueToday.isEmpty)
    }

    @Test("a habit not scheduled today is absent from the due list but present off-schedule")
    func offScheduleHabitPartitionedOutOfDueList() async throws {
        let store = try makeStore()
        let mondayOnly = makeHabit(schedule: .weekdays([.monday]), createdAt: day(0))
        try await store.insert(mondayOnly)
        let service = makeService(store: store, today: day(4)) // Friday

        let snapshot = await service.todaysSnapshot()
        #expect(snapshot.dueToday.isEmpty)
        #expect(snapshot.notScheduledToday.map(\.id) == [mondayOnly.id])
    }

    @Test("a single read partitions habits into due and off-schedule")
    func partitionsDueAndOffSchedule() async throws {
        let store = try makeStore()
        let due = makeHabit(schedule: .daily, createdAt: day(0), title: "Due")
        let off = makeHabit(schedule: .weekdays([.monday]), createdAt: day(0), title: "Off")
        try await store.insert(due)
        try await store.insert(off)
        let service = makeService(store: store, today: day(4)) // Friday

        let snapshot = await service.todaysSnapshot()
        #expect(snapshot.dueToday.map(\.id) == [due.id])
        #expect(snapshot.notScheduledToday.map(\.id) == [off.id])
    }

    // MARK: - Off-schedule ordering & streak

    @Test("off-schedule habits are ordered by cueTime ascending, untimed last, then by title")
    func offScheduleOrdersByCueThenTitle() async throws {
        let store = try makeStore()
        // All Monday-only, so all off-schedule on the Friday under test.
        let morning = makeHabit(schedule: .weekdays([.monday]), createdAt: day(0), title: "Morning run", cueTime: DateComponents(hour: 7))
        let evening = makeHabit(schedule: .weekdays([.monday]), createdAt: day(0), title: "Read", cueTime: DateComponents(hour: 21))
        let untimedB = makeHabit(schedule: .weekdays([.monday]), createdAt: day(0), title: "Brush teeth", cueTime: nil)
        let untimedA = makeHabit(schedule: .weekdays([.monday]), createdAt: day(0), title: "Apple", cueTime: nil)
        for entry in [evening, untimedB, morning, untimedA] { try await store.insert(entry) }
        let service = makeService(store: store, today: day(4)) // Friday

        let titles = await service.todaysSnapshot().notScheduledToday.map(\.title)
        #expect(titles == ["Morning run", "Read", "Apple", "Brush teeth"])
    }

    @Test("off-schedule streak reports the run through the last scheduled day")
    func offScheduleStreakCountsLastScheduledDay() async throws {
        let store = try makeStore()
        // Runs Mon/Thu; today is Saturday. Both scheduled days in range completed → streak 2 (Monday + Thursday).
        let habit = makeHabit(schedule: .weekdays([.monday, .thursday]), createdAt: day(0))
        try await store.insert(habit)
        for offset in [0, 3] { // the Monday and Thursday in range
            try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(offset)))
        }
        let service = makeService(store: store, today: day(5)) // Saturday

        let off = try #require(await service.todaysSnapshot().notScheduledToday.first)
        #expect(off.currentStreak == 2) // Monday + Thursday, both scheduled+completed
    }

    @Test("off-schedule streak is zero when the last scheduled day was missed")
    func offScheduleStreakZeroWhenLastScheduledDayMissed() async throws {
        let store = try makeStore()
        // Runs Mon/Thu; today is Saturday. Thursday (day 3) missed → streak 0, badge hides.
        let habit = makeHabit(schedule: .weekdays([.monday, .thursday]), createdAt: day(0))
        try await store.insert(habit)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(0))) // Monday only
        let service = makeService(store: store, today: day(5)) // Saturday

        let off = try #require(await service.todaysSnapshot().notScheduledToday.first)
        #expect(off.currentStreak == 0)
    }

    // MARK: - All complete

    @Test("all complete: a daily habit completed every day reports the full streak")
    func allComplete() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        try await store.insert(habit)
        for offset in 0...4 {
            try await store.insertCompletion(
                HabitCompletion(id: UUID(), habitId: habit.id, date: day(offset))
            )
        }
        let service = makeService(store: store, today: day(4))

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 5)
        #expect(!today.missedYesterday)
    }

    // MARK: - Partial

    @Test("partial: completed and incomplete habits report independently")
    func partialCompletion() async throws {
        let store = try makeStore()
        let done = makeHabit(schedule: .daily, createdAt: day(4), title: "Done")
        let pending = makeHabit(schedule: .daily, createdAt: day(4), title: "Pending")
        try await store.insert(done)
        try await store.insert(pending)
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: done.id, date: day(4))
        )
        let service = makeService(store: store, today: day(4))

        let habits = await service.todaysSnapshot().dueToday
        let doneToday = try #require(habits.first { $0.id == done.id })
        let pendingToday = try #require(habits.first { $0.id == pending.id })
        #expect(doneToday.isCompletedToday)
        #expect(doneToday.currentStreak == 1)
        #expect(!pendingToday.isCompletedToday)
        #expect(pendingToday.currentStreak == 0)
    }

    @Test("an incomplete today does not break the running streak")
    func incompleteTodayKeepsStreak() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        try await store.insert(habit)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(2)))
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(3)))
        let service = makeService(store: store, today: day(4))

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(!today.isCompletedToday)
        #expect(today.currentStreak == 2)
    }

    // MARK: - missedYesterday

    @Test("missedYesterday is true when a scheduled habit was skipped yesterday")
    func missedYesterdayWhenSkipped() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        try await store.insert(habit)
        let service = makeService(store: store, today: day(4))

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(today.missedYesterday)
        #expect(today.currentStreak == 0)
    }

    @Test("missedYesterday is false when yesterday was completed")
    func notMissedWhenCompletedYesterday() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        try await store.insert(habit)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(3)))
        let service = makeService(store: store, today: day(4))

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(!today.missedYesterday)
    }

    @Test("missedYesterday is false for a habit created today")
    func notMissedForNewHabit() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(4))
        try await store.insert(habit)
        let service = makeService(store: store, today: day(4))

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(!today.missedYesterday)
        #expect(today.currentStreak == 0)
    }

    // MARK: - Weekday-only schedules

    @Test("weekday schedule: streak counts only scheduled days")
    func weekdayScheduleStreak() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .weekdays([.monday, .wednesday, .friday]), createdAt: day(0))
        try await store.insert(habit)
        for offset in [0, 2, 4] {
            try await store.insertCompletion(
                HabitCompletion(id: UUID(), habitId: habit.id, date: day(offset))
            )
        }
        let service = makeService(store: store, today: day(4)) // Friday

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 3)
        #expect(!today.missedYesterday) // Thursday is unscheduled
    }

    @Test("weekday schedule: missedYesterday is true when yesterday was scheduled and skipped")
    func weekdayScheduleMissedYesterday() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .weekdays([.thursday, .friday]), createdAt: day(0))
        try await store.insert(habit)
        let service = makeService(store: store, today: day(4)) // Friday, Thursday skipped

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(today.missedYesterday)
    }

    @Test("weekday schedule: missedYesterday is false when yesterday was unscheduled")
    func weekdayScheduleUnscheduledYesterday() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .weekdays([.monday, .friday]), createdAt: day(0))
        try await store.insert(habit)
        let service = makeService(store: store, today: day(4)) // Friday, Thursday unscheduled

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(!today.missedYesterday)
    }

    // MARK: - Midnight boundary

    @Test("midnight boundary: completions are bucketed by calendar day, not timestamp")
    func midnightBoundary() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        try await store.insert(habit)
        // Logged late on Friday (12:30) and late on Thursday (23:30).
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: habit.id, date: day(4).addingTimeInterval(45_000))
        )
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: habit.id, date: day(3).addingTimeInterval(84_600))
        )
        // "Now" is one minute before midnight on Friday.
        let service = makeService(store: store, now: day(4).addingTimeInterval(86_340))

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 2)
        #expect(!today.missedYesterday)
    }

    // MARK: - Ordering & cueTime

    @Test("habits are ordered by cueTime ascending, untimed last, then by title")
    func ordersByCueTimeThenTitleWithUntimedLast() async throws {
        let store = try makeStore()
        let morning = habit(title: "Morning run", cueTime: DateComponents(hour: 7, minute: 0))
        let evening = habit(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let untimedB = habit(title: "Brush teeth", cueTime: nil)
        let untimedA = habit(title: "Apple", cueTime: nil)
        try await store.insert(evening)
        try await store.insert(untimedB)
        try await store.insert(morning)
        try await store.insert(untimedA)
        let service = makeService(store: store, today: day(4))

        let titles = await service.todaysSnapshot().dueToday.map(\.title)
        #expect(titles == ["Morning run", "Read", "Apple", "Brush teeth"])
    }

    @Test("cueTime is propagated to the TodayHabit")
    func propagatesCueTime() async throws {
        let store = try makeStore()
        try await store.insert(habit(title: "Read", cueTime: DateComponents(hour: 8, minute: 30)))
        let service = makeService(store: store, today: day(4))

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(today.cueTime?.hour == 8)
        #expect(today.cueTime?.minute == 30)
    }

    // MARK: - toggleCompletion

    @Test("toggleCompletion completes an uncompleted habit, then clears it again")
    func toggleCompletionRoundTrip() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(4))
        try await store.insert(habit)
        let service = makeService(store: store, today: day(4))

        await service.toggleCompletion(habitId: habit.id)
        var today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 1)

        await service.toggleCompletion(habitId: habit.id)
        today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(!today.isCompletedToday)
        #expect(today.currentStreak == 0)
    }

    @Test("toggleCompletion notifies onCompletionChanged on both the complete and clear paths")
    func toggleNotifiesOnCompletionChanged() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(4))
        try await store.insert(habit)

        await confirmation("onCompletionChanged fires per toggle", expectedCount: 2) { changed in
            let service = makeService(store: store, today: day(4), onCompletionChanged: { changed() })
            await service.toggleCompletion(habitId: habit.id) // insert
            await service.toggleCompletion(habitId: habit.id) // delete
        }
    }

    @Test("toggleCompletion does not notify when the habit does not exist")
    func toggleDoesNotNotifyForMissingHabit() async throws {
        let store = try makeStore()

        await confirmation("no widget refresh for a no-op toggle", expectedCount: 0) { changed in
            let service = makeService(store: store, today: day(4), onCompletionChanged: { changed() })
            await service.toggleCompletion(habitId: UUID())
        }
    }

    @Test("toggleCompletion clears a completion logged earlier today")
    func toggleClearsExistingCompletion() async throws {
        let store = try makeStore()
        let habit = makeHabit(schedule: .daily, createdAt: day(4))
        try await store.insert(habit)
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: habit.id, date: day(4).addingTimeInterval(45_000))
        )
        let service = makeService(store: store, now: day(4).addingTimeInterval(86_340))

        await service.toggleCompletion(habitId: habit.id)

        let today = try #require(await service.todaysSnapshot().dueToday.first)
        #expect(!today.isCompletedToday)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataHabitStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataHabitStore(modelContainer: container)
    }

    private func makeHabit(
        schedule: Schedule,
        createdAt: Date,
        title: String = "Read",
        cueTime: DateComponents? = nil
    ) -> Habit {
        Habit(id: UUID(), title: title, schedule: schedule, cueTime: cueTime, createdAt: createdAt)
    }

    private func habit(title: String, cueTime: DateComponents?) -> Habit {
        Habit(id: UUID(), title: title, schedule: .daily, cueTime: cueTime, createdAt: day(0))
    }

    private func makeService(
        store: SwiftDataHabitStore,
        today: Date,
        onCompletionChanged: (@Sendable () -> Void)? = nil
    ) -> LocalTodayService {
        makeService(
            store: store,
            now: today.addingTimeInterval(43_200), // noon
            onCompletionChanged: onCompletionChanged
        )
    }

    private func makeService(
        store: SwiftDataHabitStore,
        now: Date,
        onCompletionChanged: (@Sendable () -> Void)? = nil
    ) -> LocalTodayService {
        LocalTodayService(
            store: store,
            calendar: calendar,
            now: { now },
            onCompletionChanged: onCompletionChanged
        )
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// 2024-01-01 00:00 UTC was a Monday; `day(4)` is the following Friday.
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}
