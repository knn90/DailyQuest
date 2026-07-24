import Testing
import Foundation
import SwiftData
@testable import Core

@Suite("SwiftDataHabitStore")
struct SwiftDataHabitStoreTests {
    // MARK: - Habit CRUD

    @Test("insert persists a habit fetchable by activeOn for a daily schedule")
    func insertDailyHabit() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Drink water", schedule: .daily)

        try await store.insert(habit)

        let active = try await store.fetchHabits(activeOn: Date(timeIntervalSince1970: 0))
        #expect(active == [habit])
    }

    @Test("update mutates persisted habit fields")
    func updateHabit() async throws {
        let store = try makeStore()
        let original = makeHabit(title: "Read", schedule: .daily)
        try await store.insert(original)

        let edited = Habit(
            id: original.id,
            title: "Read more",
            identityTag: "Reader",
            tinyVersion: "One page",
            schedule: .weekdays([.monday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: original.createdAt
        )
        try await store.update(edited)

        let active = try await store.fetchHabits(
            activeOn: monday,
            calendar: gregorian
        )
        #expect(active == [edited])
    }

    @Test("update throws when the habit does not exist")
    func updateMissingHabit() async throws {
        let store = try makeStore()

        await #expect(throws: SwiftDataHabitStore.StoreError.habitNotFound) {
            try await store.update(makeHabit(title: "Nope", schedule: .daily))
        }
    }

    @Test("archive hides the habit from fetchHabits(activeOn:)")
    func archiveHidesHabit() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Old", schedule: .daily)
        try await store.insert(habit)

        try await store.archive(id: habit.id, at: Date(timeIntervalSince1970: 1000))

        let active = try await store.fetchHabits(activeOn: Date(timeIntervalSince1970: 2000))
        #expect(active.isEmpty)
    }

    @Test("archive throws when the habit does not exist")
    func archiveMissingHabit() async throws {
        let store = try makeStore()

        await #expect(throws: SwiftDataHabitStore.StoreError.habitNotFound) {
            try await store.archive(id: UUID())
        }
    }

    @Test("delete removes the habit and cascades its completions")
    func deleteCascadesCompletions() async throws {
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataHabitStore(modelContainer: container)
        let habit = makeHabit(title: "Junk", schedule: .daily)
        try await store.insert(habit)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 100)))
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 200)))

        try await store.delete(id: habit.id)

        #expect(try await store.fetchHabit(id: habit.id) == nil)
        // Assert no orphaned completion rows survive the cascade, read from a fresh context.
        let context = ModelContext(container)
        let orphans = try context.fetch(FetchDescriptor<LocalHabitCompletion>())
        #expect(orphans.isEmpty)
    }

    @Test("delete throws when the habit does not exist")
    func deleteMissingHabit() async throws {
        let store = try makeStore()

        await #expect(throws: SwiftDataHabitStore.StoreError.habitNotFound) {
            try await store.delete(id: UUID())
        }
    }

    // MARK: - fetchHabit(id:)

    @Test("fetchHabit returns the persisted habit regardless of schedule day")
    func fetchHabitById() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Mon only", schedule: .weekdays([.monday]))
        try await store.insert(habit)

        let fetched = try await store.fetchHabit(id: habit.id)
        #expect(fetched == habit)
    }

    @Test("fetchHabit returns an archived habit so the editor can reopen it")
    func fetchHabitReturnsArchived() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Archived", schedule: .daily)
        try await store.insert(habit)
        try await store.archive(id: habit.id, at: Date(timeIntervalSince1970: 500))

        let fetched = try #require(try await store.fetchHabit(id: habit.id))
        #expect(fetched.id == habit.id)
        #expect(fetched.archivedAt == Date(timeIntervalSince1970: 500))
    }

    @Test("fetchHabit returns nil when no habit matches the id")
    func fetchHabitMissingReturnsNil() async throws {
        let store = try makeStore()

        let fetched = try await store.fetchHabit(id: UUID())
        #expect(fetched == nil)
    }

    // MARK: - fetchHabits(activeOn:)

    @Test("fetchHabits filters weekdays schedule by the requested day")
    func fetchHabitsFiltersWeekdays() async throws {
        let store = try makeStore()
        let mondayOnly = makeHabit(title: "Mon", schedule: .weekdays([.monday]))
        let friOnly = makeHabit(title: "Fri", schedule: .weekdays([.friday]))
        let everyDay = makeHabit(title: "Daily", schedule: .daily)
        try await store.insert(mondayOnly)
        try await store.insert(friOnly)
        try await store.insert(everyDay)

        let onMonday = try await store.fetchHabits(activeOn: monday, calendar: gregorian)
        #expect(onMonday.map(\.id).sorted() == [mondayOnly.id, everyDay.id].sorted())

        let onFriday = try await store.fetchHabits(activeOn: friday, calendar: gregorian)
        #expect(onFriday.map(\.id).sorted() == [friOnly.id, everyDay.id].sorted())
    }

    // MARK: - fetchActiveHabits()

    @Test("fetchActiveHabits returns every non-archived habit regardless of weekday, sorted")
    func fetchActiveHabitsReturnsAllActive() async throws {
        let store = try makeStore()
        let daily = makeHabit(title: "Daily", schedule: .daily, createdAt: Date(timeIntervalSince1970: 0))
        let friOnly = makeHabit(title: "Fri", schedule: .weekdays([.friday]), createdAt: Date(timeIntervalSince1970: 100))
        let archived = makeHabit(title: "Archived", schedule: .daily, createdAt: Date(timeIntervalSince1970: 200))
        try await store.insert(daily)
        try await store.insert(friOnly)
        try await store.insert(archived)
        try await store.archive(id: archived.id, at: Date(timeIntervalSince1970: 300))

        let active = try await store.fetchActiveHabits()

        // Friday-only habit is included even though no day is requested; archived is excluded.
        #expect(active.map(\.id) == [daily.id, friOnly.id])
    }

    @Test("fetchActiveHabits returns an empty array when there are no active habits")
    func fetchActiveHabitsEmpty() async throws {
        let store = try makeStore()

        #expect(try await store.fetchActiveHabits().isEmpty)
    }

    // MARK: - Completions

    @Test("insertCompletion attaches to the parent habit")
    func insertCompletion() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Read", schedule: .daily)
        try await store.insert(habit)

        let completion = HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 100))
        try await store.insertCompletion(completion)

        let stored = try await store.fetchCompletions(
            habitId: habit.id,
            from: Date(timeIntervalSince1970: 0),
            to: Date(timeIntervalSince1970: 1000)
        )
        #expect(stored == [completion])
    }

    @Test("insertCompletion throws when the parent habit is missing")
    func insertCompletionMissingHabit() async throws {
        let store = try makeStore()
        let completion = HabitCompletion(id: UUID(), habitId: UUID(), date: Date(timeIntervalSince1970: 100))

        await #expect(throws: SwiftDataHabitStore.StoreError.habitNotFound) {
            try await store.insertCompletion(completion)
        }
    }

    @Test("deleteCompletion removes only the matching date")
    func deleteCompletion() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Read", schedule: .daily)
        try await store.insert(habit)

        let keep = HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 100))
        let drop = HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 200))
        try await store.insertCompletion(keep)
        try await store.insertCompletion(drop)

        try await store.deleteCompletion(habitId: habit.id, date: drop.date)

        let remaining = try await store.fetchCompletions(
            habitId: habit.id,
            from: Date(timeIntervalSince1970: 0),
            to: Date(timeIntervalSince1970: 1000)
        )
        #expect(remaining == [keep])
    }

    @Test("fetchCompletions returns only entries within [from, to)")
    func fetchCompletionsRange() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Read", schedule: .daily)
        try await store.insert(habit)

        let before = HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 50))
        let inRangeA = HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 100))
        let inRangeB = HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 150))
        let upperBound = HabitCompletion(id: UUID(), habitId: habit.id, date: Date(timeIntervalSince1970: 200))
        for completion in [before, inRangeA, inRangeB, upperBound] {
            try await store.insertCompletion(completion)
        }

        let result = try await store.fetchCompletions(
            habitId: habit.id,
            from: Date(timeIntervalSince1970: 100),
            to: Date(timeIntervalSince1970: 200)
        )
        #expect(result == [inRangeA, inRangeB])
    }

    // MARK: - completedDays(for:upTo:)

    @Test("completedDays normalizes to midnights and spans [createdAt, upTo] inclusive")
    func completedDaysBounds() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Read", schedule: .daily, createdAt: monday)
        try await store.insert(habit)
        // Before creation (excluded), mid-day on the upTo day (included), and the day after (excluded).
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: habit.id, date: monday.addingTimeInterval(-3_600))
        )
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: habit.id, date: monday.addingTimeInterval(45_000))
        )
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: habit.id, date: monday.addingTimeInterval(86_400 + 45_000))
        )

        let days = try await store.completedDays(for: habit, upTo: monday, calendar: gregorian)

        // Only the mid-day completion on `monday` qualifies, normalized to that day's midnight.
        #expect(days == [monday])
    }

    @Test("completedDays returns an empty set when the habit has no completions")
    func completedDaysEmpty() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Read", schedule: .daily, createdAt: monday)
        try await store.insert(habit)

        #expect(try await store.completedDays(for: habit, upTo: monday, calendar: gregorian).isEmpty)
    }

    // MARK: - habitsWithCompletedDays(activeOn:)

    // The batched read replaced a per-habit `completedDays` call. Pin it to the path it replaced:
    // any divergence in filtering, bucketing or ordering shows up here rather than as drift between
    // the Today list and the widget.
    @Test("habitsWithCompletedDays matches fetchHabits + per-habit completedDays")
    func batchedReadMatchesPerHabitPath() async throws {
        let store = try makeStore()
        let daily = makeHabit(title: "Daily", schedule: .daily, createdAt: monday)
        let mondays = makeHabit(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday)
        try await store.insert(daily)
        try await store.insert(mondays)
        for habit in [daily, mondays] {
            try await store.insertCompletion(
                HabitCompletion(id: UUID(), habitId: habit.id, date: monday)
            )
        }

        let batched = try await store.habitsWithCompletedDays(activeOn: monday, calendar: gregorian)

        let expected = try await store.fetchHabits(activeOn: monday, calendar: gregorian)
        #expect(batched.map(\.habit) == expected)
        for habit in expected {
            let perHabit = try await store.completedDays(for: habit, upTo: monday, calendar: gregorian)
            #expect(batched.first { $0.habit.id == habit.id }?.completedDays == perHabit)
        }
    }

    @Test("habitsWithCompletedDays applies the same weekday filter as fetchHabits")
    func batchedReadHonoursSchedule() async throws {
        let store = try makeStore()
        try await store.insert(makeHabit(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday))

        let onMonday = try await store.habitsWithCompletedDays(activeOn: monday, calendar: gregorian)
        let onFriday = try await store.habitsWithCompletedDays(activeOn: friday, calendar: gregorian)

        #expect(onMonday.count == 1)
        #expect(onFriday.isEmpty)
    }

    @Test("habitsWithCompletedDays excludes completions after the requested day")
    func batchedReadClampsToRequestedDay() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Daily", schedule: .daily, createdAt: monday)
        try await store.insert(habit)
        let laterInWeek = monday.addingDays(2, in: gregorian)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: monday))
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: laterInWeek))

        let entries = try await store.habitsWithCompletedDays(activeOn: monday, calendar: gregorian)

        #expect(entries.first?.completedDays == [monday])
    }

    // MARK: - allHabitsWithCompletedDays(asOf:)

    // The primitive `habitsWithCompletedDays(activeOn:)` is defined in terms of: same completion
    // window, same exclusions, minus the weekday filter.

    @Test("allHabitsWithCompletedDays returns habits not scheduled on the requested day")
    func unfilteredReadIgnoresSchedule() async throws {
        let store = try makeStore()
        try await store.insert(makeHabit(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday))

        let unfiltered = try await store.allHabitsWithCompletedDays(asOf: friday, calendar: gregorian)

        #expect(unfiltered.map(\.habit.title) == ["Mondays"])
        #expect(try await store.habitsWithCompletedDays(activeOn: friday, calendar: gregorian).isEmpty)
    }

    @Test("allHabitsWithCompletedDays excludes archived habits")
    func unfilteredReadExcludesArchived() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Read", schedule: .daily, createdAt: monday)
        try await store.insert(habit)
        try await store.archive(id: habit.id, at: monday)

        #expect(try await store.allHabitsWithCompletedDays(asOf: monday, calendar: gregorian).isEmpty)
    }

    @Test("allHabitsWithCompletedDays excludes completions after the requested day")
    func unfilteredReadClampsToRequestedDay() async throws {
        let store = try makeStore()
        let habit = makeHabit(title: "Daily", schedule: .daily, createdAt: monday)
        try await store.insert(habit)
        let laterInWeek = monday.addingDays(2, in: gregorian)
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: monday))
        try await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habit.id, date: laterInWeek))

        let entries = try await store.allHabitsWithCompletedDays(asOf: monday, calendar: gregorian)

        #expect(entries.first?.completedDays == [monday])
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataHabitStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataHabitStore(modelContainer: container)
    }

    private func makeHabit(
        title: String,
        schedule: Schedule,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) -> Habit {
        Habit(id: UUID(), title: title, schedule: schedule, createdAt: createdAt)
    }

    private var gregorian: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal
    }

    /// 2024-01-01 was a Monday (UTC).
    private var monday: Date { Date(timeIntervalSince1970: 1_704_067_200) }
    /// 2024-01-05 was a Friday (UTC).
    private var friday: Date { Date(timeIntervalSince1970: 1_704_412_800) }
}
