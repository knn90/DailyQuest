import Testing
import Foundation
@testable import Core

@Suite("WidgetSnapshotReader")
struct WidgetSnapshotReaderTests {
    // MARK: - Empty state

    @Test("empty store yields an empty snapshot with a zero streak")
    func emptyStore() async throws {
        let store = try makeStore()
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let snapshot = await reader.snapshot(asOf: day(4))

        #expect(snapshot.habits.isEmpty)
        #expect(snapshot.isEmpty)
        #expect(snapshot.currentStreak == 0)
        #expect(snapshot.remainingCount == 0)
        #expect(snapshot.nextHabit == nil)
        #expect(snapshot.completedFraction == 0)
    }

    @Test("no habits scheduled today yields an empty snapshot even when other-day habits exist")
    func noHabitsScheduledToday() async throws {
        let store = try makeStore()
        try await store.insert(makeHabit(schedule: .weekdays([.monday]), createdAt: day(0)))
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let snapshot = await reader.snapshot(asOf: day(4)) // Friday

        #expect(snapshot.isEmpty)
        #expect(snapshot.currentStreak == 0)
    }

    // MARK: - Read path matches Today

    @Test("snapshot habits match the fetchHabits(activeOn:) filter for the day")
    func matchesActiveOnFilter() async throws {
        let store = try makeStore()
        let daily = makeHabit(schedule: .daily, createdAt: day(0), title: "Daily")
        let friOnly = makeHabit(schedule: .weekdays([.friday]), createdAt: day(0), title: "Fri")
        let monOnly = makeHabit(schedule: .weekdays([.monday]), createdAt: day(0), title: "Mon")
        for habit in [daily, friOnly, monOnly] { try await store.insert(habit) }
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let ids = await reader.snapshot(asOf: day(4)).habits.map(\.id) // Friday

        #expect(Set(ids) == [daily.id, friOnly.id])
    }

    @Test("isCompletedToday reflects a same-day completion")
    func isCompletedTodayReflectsCompletion() async throws {
        let store = try makeStore()
        let done = makeHabit(schedule: .daily, createdAt: day(4), title: "Done")
        let pending = makeHabit(schedule: .daily, createdAt: day(4), title: "Pending")
        try await store.insert(done)
        try await store.insert(pending)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: done.id, date: day(4)))
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let snapshot = await reader.snapshot(asOf: day(4))

        #expect(snapshot.habits.first { $0.id == done.id }?.isCompletedToday == true)
        #expect(snapshot.habits.first { $0.id == pending.id }?.isCompletedToday == false)
    }

    // MARK: - Streak

    @Test("currentStreak is the max per-habit current streak")
    func currentStreakIsMaxPerHabit() async throws {
        let store = try makeStore()
        // Long streak habit: completed days 0...3 (not today) -> streak 4 (incomplete today OK).
        let long = makeHabit(schedule: .daily, createdAt: day(0), title: "Long")
        // Short streak habit: created day 3, completed day 3 only -> streak 1.
        let short = makeHabit(schedule: .daily, createdAt: day(3), title: "Short")
        try await store.insert(long)
        try await store.insert(short)
        for offset in 0...3 {
            try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: long.id, date: day(offset)))
        }
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: short.id, date: day(3)))
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let snapshot = await reader.snapshot(asOf: day(4))

        // StreakCalculator: long = 4 (days 0-3), short = 1 (day 3). Max = 4.
        #expect(snapshot.currentStreak == 4)
    }

    // MARK: - Midnight boundary

    @Test("asOf mid-day is normalized to the day: completions bucket by calendar day, not timestamp")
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
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        // "Now" is one minute before midnight on Friday — not a midnight-exact date.
        let snapshot = await reader.snapshot(asOf: day(4).addingTimeInterval(86_340))

        #expect(snapshot.habits.first?.isCompletedToday == true)
        #expect(snapshot.currentStreak == 2)
        #expect(snapshot.remainingCount == 0)
    }

    // MARK: - Derived counts + ordering

    @Test("remainingCount, nextHabit and completedFraction derive from completion state in display order")
    func derivedCounts() async throws {
        let store = try makeStore()
        let morning = makeHabit(schedule: .daily, createdAt: day(4), title: "Run", cueTime: DateComponents(hour: 7))
        let evening = makeHabit(schedule: .daily, createdAt: day(4), title: "Read", cueTime: DateComponents(hour: 21))
        let untimed = makeHabit(schedule: .daily, createdAt: day(4), title: "Brush", cueTime: nil)
        for habit in [evening, untimed, morning] { try await store.insert(habit) }
        // Complete the morning one only.
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: morning.id, date: day(4)))
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let snapshot = await reader.snapshot(asOf: day(4))

        #expect(snapshot.habits.map(\.title) == ["Run", "Read", "Brush"]) // cueTime asc, untimed last
        #expect(snapshot.remainingCount == 2)
        #expect(snapshot.nextHabit?.title == "Read") // first incomplete in display order
        #expect(abs(snapshot.completedFraction - 1.0 / 3.0) < 1e-9)
    }

    @Test("all habits complete: nothing remaining, no next habit, full fraction")
    func allComplete() async throws {
        let store = try makeStore()
        let first = makeHabit(schedule: .daily, createdAt: day(4), title: "A")
        let second = makeHabit(schedule: .daily, createdAt: day(4), title: "B")
        try await store.insert(first)
        try await store.insert(second)
        for habit in [first, second] {
            try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(4)))
        }
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let snapshot = await reader.snapshot(asOf: day(4))

        #expect(!snapshot.isEmpty)
        #expect(snapshot.remainingCount == 0)
        #expect(snapshot.nextHabit == nil)
        #expect(snapshot.completedFraction == 1.0)
    }

    @Test("no habits complete: all remaining, first is next, zero fraction")
    func noneComplete() async throws {
        let store = try makeStore()
        try await store.insert(makeHabit(schedule: .daily, createdAt: day(4), title: "A"))
        try await store.insert(makeHabit(schedule: .daily, createdAt: day(4), title: "B"))
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let snapshot = await reader.snapshot(asOf: day(4))

        #expect(snapshot.remainingCount == 2)
        #expect(snapshot.nextHabit?.title == "A")
        #expect(snapshot.completedFraction == 0)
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
