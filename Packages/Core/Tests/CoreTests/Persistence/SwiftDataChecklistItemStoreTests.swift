import Testing
import Foundation
import SwiftData
@testable import Core

@Suite("SwiftDataChecklistItemStore")
struct SwiftDataChecklistItemStoreTests {
    // MARK: - ChecklistItem CRUD

    @Test("insert persists a task fetchable by activeOn for a daily schedule")
    func insertDailyChecklistItem() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Drink water", schedule: .daily)

        try await store.insert(checklistItem)

        let active = try await store.fetchChecklistItems(activeOn: Date(timeIntervalSince1970: 0))
        #expect(active == [checklistItem])
    }

    @Test("update mutates persisted task fields")
    func updateChecklistItem() async throws {
        let store = try makeStore()
        let original = makeChecklistItem(title: "Read", schedule: .daily)
        try await store.insert(original)

        let edited = ChecklistItem(
            id: original.id,
            title: "Read more",
            details: "Reader",
            schedule: .weekdays([.monday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: original.createdAt
        )
        try await store.update(edited)

        let active = try await store.fetchChecklistItems(
            activeOn: monday,
            calendar: gregorian
        )
        #expect(active == [edited])
    }

    @Test("update throws when the task does not exist")
    func updateMissingChecklistItem() async throws {
        let store = try makeStore()

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await store.update(makeChecklistItem(title: "Nope", schedule: .daily))
        }
    }

    @Test("archive hides the task from fetchChecklistItems(activeOn:)")
    func archiveHidesChecklistItem() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Old", schedule: .daily)
        try await store.insert(checklistItem)

        try await store.archive(id: checklistItem.id, at: Date(timeIntervalSince1970: 1000))

        let active = try await store.fetchChecklistItems(activeOn: Date(timeIntervalSince1970: 2000))
        #expect(active.isEmpty)
    }

    @Test("archive throws when the task does not exist")
    func archiveMissingChecklistItem() async throws {
        let store = try makeStore()

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await store.archive(id: UUID())
        }
    }

    @Test("delete removes the task and cascades its completions")
    func deleteCascadesCompletions() async throws {
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataChecklistItemStore(modelContainer: container)
        let checklistItem = makeChecklistItem(title: "Junk", schedule: .daily)
        try await store.insert(checklistItem)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100)))
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 200)))

        try await store.delete(id: checklistItem.id)

        #expect(try await store.fetchChecklistItem(id: checklistItem.id) == nil)
        // Assert no orphaned completion rows survive the cascade, read from a fresh context.
        let context = ModelContext(container)
        let orphans = try context.fetch(FetchDescriptor<LocalChecklistItemCompletion>())
        #expect(orphans.isEmpty)
    }

    @Test("delete throws when the task does not exist")
    func deleteMissingChecklistItem() async throws {
        let store = try makeStore()

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await store.delete(id: UUID())
        }
    }

    // MARK: - fetchChecklistItem(id:)

    @Test("fetchChecklistItem returns the persisted task regardless of schedule day")
    func fetchChecklistItemById() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Mon only", schedule: .weekdays([.monday]))
        try await store.insert(checklistItem)

        let fetched = try await store.fetchChecklistItem(id: checklistItem.id)
        #expect(fetched == checklistItem)
    }

    @Test("fetchChecklistItem returns an archived task so the editor can reopen it")
    func fetchChecklistItemReturnsArchived() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Archived", schedule: .daily)
        try await store.insert(checklistItem)
        try await store.archive(id: checklistItem.id, at: Date(timeIntervalSince1970: 500))

        let fetched = try #require(try await store.fetchChecklistItem(id: checklistItem.id))
        #expect(fetched.id == checklistItem.id)
        #expect(fetched.archivedAt == Date(timeIntervalSince1970: 500))
    }

    @Test("fetchChecklistItem returns nil when no task matches the id")
    func fetchChecklistItemMissingReturnsNil() async throws {
        let store = try makeStore()

        let fetched = try await store.fetchChecklistItem(id: UUID())
        #expect(fetched == nil)
    }

    // MARK: - fetchChecklistItems(activeOn:)

    @Test("fetchChecklistItems filters weekdays schedule by the requested day")
    func fetchChecklistItemsFiltersWeekdays() async throws {
        let store = try makeStore()
        let mondayOnly = makeChecklistItem(title: "Mon", schedule: .weekdays([.monday]))
        let friOnly = makeChecklistItem(title: "Fri", schedule: .weekdays([.friday]))
        let everyDay = makeChecklistItem(title: "Daily", schedule: .daily)
        try await store.insert(mondayOnly)
        try await store.insert(friOnly)
        try await store.insert(everyDay)

        let onMonday = try await store.fetchChecklistItems(activeOn: monday, calendar: gregorian)
        #expect(onMonday.map(\.id).sorted() == [mondayOnly.id, everyDay.id].sorted())

        let onFriday = try await store.fetchChecklistItems(activeOn: friday, calendar: gregorian)
        #expect(onFriday.map(\.id).sorted() == [friOnly.id, everyDay.id].sorted())
    }

    // MARK: - fetchActiveChecklistItems()

    @Test("fetchActiveChecklistItems returns every non-archived task regardless of weekday, sorted")
    func fetchActiveChecklistItemsReturnsAllActive() async throws {
        let store = try makeStore()
        let daily = makeChecklistItem(title: "Daily", schedule: .daily, createdAt: Date(timeIntervalSince1970: 0))
        let friOnly = makeChecklistItem(title: "Fri", schedule: .weekdays([.friday]), createdAt: Date(timeIntervalSince1970: 100))
        let archived = makeChecklistItem(title: "Archived", schedule: .daily, createdAt: Date(timeIntervalSince1970: 200))
        try await store.insert(daily)
        try await store.insert(friOnly)
        try await store.insert(archived)
        try await store.archive(id: archived.id, at: Date(timeIntervalSince1970: 300))

        let active = try await store.fetchActiveChecklistItems()

        // Friday-only task is included even though no day is requested; archived is excluded.
        #expect(active.map(\.id) == [daily.id, friOnly.id])
    }

    @Test("fetchActiveChecklistItems returns an empty array when there are no active checklistItems")
    func fetchActiveChecklistItemsEmpty() async throws {
        let store = try makeStore()

        #expect(try await store.fetchActiveChecklistItems().isEmpty)
    }

    // MARK: - Completions

    @Test("insertCompletion attaches to the parent checklistItem")
    func insertCompletion() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .daily)
        try await store.insert(checklistItem)

        let completion = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100))
        try await store.insertCompletion(completion)

        let stored = try await store.fetchCompletions(
            checklistItemId: checklistItem.id,
            from: Date(timeIntervalSince1970: 0),
            to: Date(timeIntervalSince1970: 1000)
        )
        #expect(stored == [completion])
    }

    @Test("insertCompletion throws when the parent task is missing")
    func insertCompletionMissingChecklistItem() async throws {
        let store = try makeStore()
        let completion = ChecklistItemCompletion(id: UUID(), checklistItemId: UUID(), date: Date(timeIntervalSince1970: 100))

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await store.insertCompletion(completion)
        }
    }

    @Test("deleteCompletion removes only the matching date")
    func deleteCompletion() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .daily)
        try await store.insert(checklistItem)

        let keep = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100))
        let drop = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 200))
        try await store.insertCompletion(keep)
        try await store.insertCompletion(drop)

        try await store.deleteCompletion(checklistItemId: checklistItem.id, date: drop.date)

        let remaining = try await store.fetchCompletions(
            checklistItemId: checklistItem.id,
            from: Date(timeIntervalSince1970: 0),
            to: Date(timeIntervalSince1970: 1000)
        )
        #expect(remaining == [keep])
    }

    @Test("fetchCompletions returns only entries within [from, to)")
    func fetchCompletionsRange() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .daily)
        try await store.insert(checklistItem)

        let before = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 50))
        let inRangeA = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100))
        let inRangeB = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 150))
        let upperBound = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 200))
        for completion in [before, inRangeA, inRangeB, upperBound] {
            try await store.insertCompletion(completion)
        }

        let result = try await store.fetchCompletions(
            checklistItemId: checklistItem.id,
            from: Date(timeIntervalSince1970: 100),
            to: Date(timeIntervalSince1970: 200)
        )
        #expect(result == [inRangeA, inRangeB])
    }

    // MARK: - completedDays(for:upTo:)

    @Test("completedDays normalizes to midnights and spans [createdAt, upTo] inclusive")
    func completedDaysBounds() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .daily, createdAt: monday)
        try await store.insert(checklistItem)
        // Before creation (excluded), mid-day on the upTo day (included), and the day after (excluded).
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday.addingTimeInterval(-3_600))
        )
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday.addingTimeInterval(45_000))
        )
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday.addingTimeInterval(86_400 + 45_000))
        )

        let days = try await store.completedDays(for: checklistItem, upTo: monday, calendar: gregorian)

        // Only the mid-day completion on `monday` qualifies, normalized to that day's midnight.
        #expect(days == [monday])
    }

    @Test("completedDays returns an empty set when the task has no completions")
    func completedDaysEmpty() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .daily, createdAt: monday)
        try await store.insert(checklistItem)

        #expect(try await store.completedDays(for: checklistItem, upTo: monday, calendar: gregorian).isEmpty)
    }

    // MARK: - checklistItemsWithCompletedDays(activeOn:)

    // The batched read replaced a per-task `completedDays` call. Pin it to the path it replaced:
    // any divergence in filtering, bucketing or ordering shows up here rather than as drift between
    // the Today list and the widget.
    @Test("checklistItemsWithCompletedDays matches fetchChecklistItems + per-task completedDays")
    func batchedReadMatchesPerChecklistItemPath() async throws {
        let store = try makeStore()
        let daily = makeChecklistItem(title: "Daily", schedule: .daily, createdAt: monday)
        let mondays = makeChecklistItem(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday)
        try await store.insert(daily)
        try await store.insert(mondays)
        for checklistItem in [daily, mondays] {
            try await store.insertCompletion(
                ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday)
            )
        }

        let batched = try await store.checklistItemsWithCompletedDays(activeOn: monday, calendar: gregorian)

        let expected = try await store.fetchChecklistItems(activeOn: monday, calendar: gregorian)
        #expect(batched.map(\.checklistItem) == expected)
        for checklistItem in expected {
            let perChecklistItem = try await store.completedDays(for: checklistItem, upTo: monday, calendar: gregorian)
            #expect(batched.first { $0.checklistItem.id == checklistItem.id }?.completedDays == perChecklistItem)
        }
    }

    @Test("checklistItemsWithCompletedDays applies the same weekday filter as fetchChecklistItems")
    func batchedReadHonoursSchedule() async throws {
        let store = try makeStore()
        try await store.insert(makeChecklistItem(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday))

        let onMonday = try await store.checklistItemsWithCompletedDays(activeOn: monday, calendar: gregorian)
        let onFriday = try await store.checklistItemsWithCompletedDays(activeOn: friday, calendar: gregorian)

        #expect(onMonday.count == 1)
        #expect(onFriday.isEmpty)
    }

    @Test("checklistItemsWithCompletedDays excludes completions after the requested day")
    func batchedReadClampsToRequestedDay() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Daily", schedule: .daily, createdAt: monday)
        try await store.insert(checklistItem)
        let laterInWeek = monday.addingDays(2, in: gregorian)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday))
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: laterInWeek))

        let entries = try await store.checklistItemsWithCompletedDays(activeOn: monday, calendar: gregorian)

        #expect(entries.first?.completedDays == [monday])
    }

    // MARK: - allChecklistItemsWithCompletedDays(asOf:)

    // The primitive `checklistItemsWithCompletedDays(activeOn:)` is defined in terms of: same completion
    // window, same exclusions, minus the weekday filter.

    @Test("allChecklistItemsWithCompletedDays returns tasks not scheduled on the requested day")
    func unfilteredReadIgnoresSchedule() async throws {
        let store = try makeStore()
        try await store.insert(makeChecklistItem(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday))

        let unfiltered = try await store.allChecklistItemsWithCompletedDays(asOf: friday, calendar: gregorian)

        #expect(unfiltered.map(\.checklistItem.title) == ["Mondays"])
        #expect(try await store.checklistItemsWithCompletedDays(activeOn: friday, calendar: gregorian).isEmpty)
    }

    @Test("allChecklistItemsWithCompletedDays excludes archived checklistItems")
    func unfilteredReadExcludesArchived() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .daily, createdAt: monday)
        try await store.insert(checklistItem)
        try await store.archive(id: checklistItem.id, at: monday)

        #expect(try await store.allChecklistItemsWithCompletedDays(asOf: monday, calendar: gregorian).isEmpty)
    }

    @Test("allChecklistItemsWithCompletedDays excludes completions after the requested day")
    func unfilteredReadClampsToRequestedDay() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(title: "Daily", schedule: .daily, createdAt: monday)
        try await store.insert(checklistItem)
        let laterInWeek = monday.addingDays(2, in: gregorian)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday))
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: laterInWeek))

        let entries = try await store.allChecklistItemsWithCompletedDays(asOf: monday, calendar: gregorian)

        #expect(entries.first?.completedDays == [monday])
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataChecklistItemStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataChecklistItemStore(modelContainer: container)
    }

    private func makeChecklistItem(
        title: String,
        schedule: Schedule,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: schedule, createdAt: createdAt)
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
