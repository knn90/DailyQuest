import Testing
import Foundation
import SwiftData
@testable import Core

@Suite("HabitCompletionToggler")
struct HabitCompletionTogglerTests {
    @Test("toggle completes an uncompleted habit, then clears it again")
    func togglesInsertThenDelete() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(4))
        try await store.insert(habit)
        let toggler = makeToggler(store: store, today: day(4))

        let completed = await toggler.toggle(habitId: habit.id)
        #expect(completed)
        #expect(try await completions(in: store, for: habit).count == 1)

        let cleared = await toggler.toggle(habitId: habit.id)
        #expect(cleared)
        #expect(try await completions(in: store, for: habit).isEmpty)
    }

    @Test("toggle stores the completion at start of day, not at the current instant")
    func insertsAtStartOfDay() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(4))
        try await store.insert(habit)
        // 23:59 — a naive implementation storing `now()` would land just before midnight.
        let toggler = makeToggler(store: store, now: day(4).addingTimeInterval(86_340))

        await toggler.toggle(habitId: habit.id)

        let completion = try #require(await completions(in: store, for: habit).first)
        #expect(completion.date == day(4))
    }

    @Test("toggle clears a completion logged earlier today")
    func clearsMidDayCompletion() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(4))
        try await store.insert(habit)
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: habit.id, date: day(4).addingTimeInterval(45_000))
        )
        let toggler = makeToggler(store: store, now: day(4).addingTimeInterval(86_340))

        let cleared = await toggler.toggle(habitId: habit.id)

        #expect(cleared)
        #expect(try await completions(in: store, for: habit).isEmpty)
    }

    @Test("toggle writes nothing and reports no change when the habit does not exist")
    func unknownHabitIsNoOp() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(4))
        try await store.insert(habit)
        let toggler = makeToggler(store: store, today: day(4))

        let changed = await toggler.toggle(habitId: UUID())

        #expect(!changed)
        #expect(try await completions(in: store, for: habit).isEmpty)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataHabitStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataHabitStore(modelContainer: container)
    }

    private func makeHabit(createdAt: Date, title: String = "Read") -> Habit {
        Habit(id: UUID(), title: title, schedule: .daily, createdAt: createdAt)
    }

    private func makeToggler(store: SwiftDataHabitStore, today: Date) -> HabitCompletionToggler {
        makeToggler(store: store, now: today.addingTimeInterval(43_200)) // noon
    }

    private func makeToggler(store: SwiftDataHabitStore, now: Date) -> HabitCompletionToggler {
        HabitCompletionToggler(store: store, calendar: calendar, now: { now })
    }

    /// Every completion on record for `habit`, irrespective of day.
    private func completions(in store: SwiftDataHabitStore, for habit: Habit) async throws -> [HabitCompletion] {
        try await store.fetchCompletions(habitId: habit.id, from: day(0), to: day(30))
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
