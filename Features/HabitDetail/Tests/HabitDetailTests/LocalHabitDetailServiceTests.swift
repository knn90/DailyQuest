import Testing
import Foundation
import Core
@testable import HabitDetail

@Suite("LocalHabitDetailService")
struct LocalHabitDetailServiceTests {
    @Test("habit(id:) returns the stored habit")
    func fetchesHabit() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(0))
        try await store.insert(habit)
        let service = makeService(store: store)

        #expect(await service.habit(id: habit.id)?.id == habit.id)
    }

    @Test("habit(id:) returns nil for an unknown id")
    func unknownHabitIsNil() async throws {
        let service = makeService(store: try makeStore())

        #expect(await service.habit(id: UUID()) == nil)
    }

    @Test("completions are returned within the range, sorted ascending")
    func completionsSorted() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(0))
        try await store.insert(habit)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(3)))
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(1)))
        let service = makeService(store: store)

        let result = await service.completions(forHabitId: habit.id, from: day(0), to: day(5))
        #expect(result.map(\.date) == [day(1), day(3)])
    }

    @Test("completions de-duplicate to one per calendar day")
    func dedupPerDay() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(0))
        try await store.insert(habit)
        // Two completions on day 2 at different times of day.
        let earlier = day(2).addingTimeInterval(3_600)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: earlier))
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(2).addingTimeInterval(40_000)))
        let service = makeService(store: store)

        let result = await service.completions(forHabitId: habit.id, from: day(0), to: day(5))
        #expect(result.count == 1)
        #expect(result.first?.date == earlier) // earliest of the day survives
    }

    @Test("completions for an unknown habit are empty (habitNotFound is swallowed)")
    func unknownHabitCompletionsEmpty() async throws {
        let service = makeService(store: try makeStore())

        #expect(await service.completions(forHabitId: UUID(), from: day(0), to: day(5)).isEmpty)
    }

    @Test("completions are scoped to the requested habit")
    func completionsScopedToHabit() async throws {
        let store = try makeStore()
        let a = makeHabit(createdAt: day(0), title: "A")
        let b = makeHabit(createdAt: day(0), title: "B")
        try await store.insert(a)
        try await store.insert(b)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: a.id, date: day(1)))
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: b.id, date: day(2)))
        let service = makeService(store: store)

        let result = await service.completions(forHabitId: a.id, from: day(0), to: day(5))
        #expect(result.map(\.date) == [day(1)])
    }

    @Test("the range upper bound is exclusive")
    func rangeUpperBoundExclusive() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(0))
        try await store.insert(habit)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: day(5)))
        let service = makeService(store: store)

        #expect(await service.completions(forHabitId: habit.id, from: day(0), to: day(5)).isEmpty)
    }

    @Test("empty when no completions in range")
    func emptyRange() async throws {
        let store = try makeStore()
        let habit = makeHabit(createdAt: day(0))
        try await store.insert(habit)
        let service = makeService(store: store)

        #expect(await service.completions(forHabitId: habit.id, from: day(0), to: day(5)).isEmpty)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataHabitStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataHabitStore(modelContainer: container)
    }

    private func makeService(store: SwiftDataHabitStore) -> LocalHabitDetailService {
        LocalHabitDetailService(store: store, calendar: calendar)
    }

    private func makeHabit(createdAt: Date, title: String = "Read") -> Habit {
        Habit(id: UUID(), title: title, schedule: .daily, createdAt: createdAt)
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
