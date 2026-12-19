import Testing
import Foundation
import SwiftData
@testable import Core
import CoreTestSupport

@Suite("SwiftDataChecklistItemStore")
struct SwiftDataChecklistItemStoreTests {
    // MARK: - ChecklistItem CRUD

    @Test("insert persists a task fetchable by activeOn for a daily schedule")
    func insertDailyChecklistItem() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Drink water", schedule: .everyDay)

        try await sut.insert(checklistItem)

        let active = try await sut.fetchChecklistItems(activeOn: Date(timeIntervalSince1970: 0), calendar: gregorian)
        #expect(active == [checklistItem])
    }

    @Test("update mutates persisted task fields")
    func updateChecklistItem() async throws {
        let sut = try makeSUT()
        let original = makeChecklistItem(title: "Read", schedule: .everyDay)
        try await sut.insert(original)
        let edited = ChecklistItem(
            id: original.id,
            title: "Read more",
            details: "Reader",
            schedule: .weekdays([.monday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: original.createdAt
        )

        try await sut.update(edited)

        let active = try await sut.fetchChecklistItems(
            activeOn: monday,
            calendar: gregorian
        )
        #expect(active == [edited])
    }

    @Test("insert then update round-trips every Schedule kind", arguments: everyScheduleKind)
    func roundTripsEverySchedule(_ schedule: Schedule) async throws {
        let sut = try makeSUT()
        let original = makeChecklistItem(title: "Water plants", schedule: .everyDay)
        let edited = ChecklistItem(id: original.id, title: original.title, schedule: schedule, createdAt: original.createdAt)
        try await sut.insert(makeChecklistItem(title: "Inserted", schedule: schedule))
        try await sut.insert(original)

        try await sut.update(edited)

        let all = try await sut.fetchActiveChecklistItems()
        #expect(all.map(\.schedule) == [schedule, schedule])
        #expect(try await sut.fetchChecklistItem(id: original.id) == edited)
    }

    @Test("update throws when the task does not exist")
    func updateMissingChecklistItem() async throws {
        let sut = try makeSUT()

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await sut.update(makeChecklistItem(title: "Nope", schedule: .everyDay))
        }
    }

    @Test("archive hides the task from fetchChecklistItems(activeOn:)")
    func archiveHidesChecklistItem() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Old", schedule: .everyDay)
        try await sut.insert(checklistItem)

        try await sut.archive(id: checklistItem.id, at: Date(timeIntervalSince1970: 1000))

        let active = try await sut.fetchChecklistItems(activeOn: Date(timeIntervalSince1970: 2000), calendar: gregorian)
        #expect(active.isEmpty)
    }

    @Test("archive throws when the task does not exist")
    func archiveMissingChecklistItem() async throws {
        let sut = try makeSUT()

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await sut.archive(id: UUID(), at: Date(timeIntervalSince1970: 1000))
        }
    }

    @Test("delete removes the task and cascades its completions")
    func deleteCascadesCompletions() async throws {
        let container = try ModelContainerFactory.make(inMemory: true)
        let sut = try makeSUT(container: container)
        let checklistItem = makeChecklistItem(title: "Junk", schedule: .everyDay)
        try await sut.insert(checklistItem)
        try await sut.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100)))
        try await sut.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 200)))

        try await sut.delete(id: checklistItem.id)

        #expect(try await sut.fetchChecklistItem(id: checklistItem.id) == nil)
        // Assert no orphaned completion rows survive the cascade, read from a fresh context.
        let context = ModelContext(container)
        let orphans = try context.fetch(FetchDescriptor<LocalChecklistItemCompletion>())
        #expect(orphans.isEmpty)
    }

    @Test("delete throws when the task does not exist")
    func deleteMissingChecklistItem() async throws {
        let sut = try makeSUT()

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await sut.delete(id: UUID())
        }
    }

    // MARK: - fetchChecklistItem(id:)

    @Test("fetchChecklistItem returns the persisted task regardless of schedule day")
    func fetchChecklistItemById() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Mon only", schedule: .weekdays([.monday]))
        try await sut.insert(checklistItem)

        let fetched = try await sut.fetchChecklistItem(id: checklistItem.id)

        #expect(fetched == checklistItem)
    }

    @Test("fetchChecklistItem returns an archived task so the editor can reopen it")
    func fetchChecklistItemReturnsArchived() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Archived", schedule: .everyDay)
        try await sut.insert(checklistItem)
        try await sut.archive(id: checklistItem.id, at: Date(timeIntervalSince1970: 500))

        let fetched = try #require(try await sut.fetchChecklistItem(id: checklistItem.id))

        #expect(fetched.id == checklistItem.id)
        #expect(fetched.archivedAt == Date(timeIntervalSince1970: 500))
    }

    @Test("fetchChecklistItem returns nil when no task matches the id")
    func fetchChecklistItemMissingReturnsNil() async throws {
        let sut = try makeSUT()

        let fetched = try await sut.fetchChecklistItem(id: UUID())

        #expect(fetched == nil)
    }

    // MARK: - fetchChecklistItems(activeOn:)

    @Test("fetchChecklistItems filters weekdays schedule by the requested day")
    func fetchChecklistItemsFiltersWeekdays() async throws {
        let sut = try makeSUT()
        let mondayOnly = makeChecklistItem(title: "Mon", schedule: .weekdays([.monday]))
        let friOnly = makeChecklistItem(title: "Fri", schedule: .weekdays([.friday]))
        let everyDay = makeChecklistItem(title: "Daily", schedule: .everyDay)
        try await sut.insert(mondayOnly)
        try await sut.insert(friOnly)
        try await sut.insert(everyDay)

        let onMonday = try await sut.fetchChecklistItems(activeOn: monday, calendar: gregorian)

        #expect(onMonday.map(\.id).sorted() == [mondayOnly.id, everyDay.id].sorted())

        let onFriday = try await sut.fetchChecklistItems(activeOn: friday, calendar: gregorian)

        #expect(onFriday.map(\.id).sorted() == [friOnly.id, everyDay.id].sorted())
    }

    @Test("fetchChecklistItems returns every Schedule kind that is due on the requested day")
    func fetchChecklistItemsReturnsEveryScheduleKind() async throws {
        let sut = try makeSUT()
        let due = Self.everyScheduleKind.map { makeChecklistItem(title: "Due", schedule: $0) }
        let notYet = makeChecklistItem(title: "Not yet", schedule: Schedule(every: 2, .day, from: CalendarDay(year: 2024, month: 1, day: 2)))
        let offWeek = makeChecklistItem(title: "Off week", schedule: Schedule(every: 2, .week([.monday]), from: CalendarDay(year: 2023, month: 12, day: 25)))
        for checklistItem in due + [notYet, offWeek] {
            try await sut.insert(checklistItem)
        }

        let onMonday = try await sut.fetchChecklistItems(activeOn: monday, calendar: gregorian)

        #expect(Set(onMonday.map(\.id)) == Set(due.map(\.id)))
    }

    // MARK: - fetchActiveChecklistItems()

    @Test("fetchActiveChecklistItems returns every non-archived task regardless of weekday, sorted")
    func fetchActiveChecklistItemsReturnsAllActive() async throws {
        let sut = try makeSUT()
        let daily = makeChecklistItem(title: "Daily", schedule: .everyDay, createdAt: Date(timeIntervalSince1970: 0))
        let friOnly = makeChecklistItem(title: "Fri", schedule: .weekdays([.friday]), createdAt: Date(timeIntervalSince1970: 100))
        let archived = makeChecklistItem(title: "Archived", schedule: .everyDay, createdAt: Date(timeIntervalSince1970: 200))
        try await sut.insert(daily)
        try await sut.insert(friOnly)
        try await sut.insert(archived)
        try await sut.archive(id: archived.id, at: Date(timeIntervalSince1970: 300))

        let active = try await sut.fetchActiveChecklistItems()

        // Friday-only task is included even though no day is requested; archived is excluded.
        #expect(active.map(\.id) == [daily.id, friOnly.id])
    }

    @Test("fetchActiveChecklistItems returns an empty array when there are no active tasks")
    func fetchActiveChecklistItemsEmpty() async throws {
        let sut = try makeSUT()

        #expect(try await sut.fetchActiveChecklistItems().isEmpty)
    }

    // MARK: - Completions

    @Test("insertCompletion attaches to the parent task")
    func insertCompletion() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .everyDay)
        try await sut.insert(checklistItem)
        let completion = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100))

        try await sut.insertCompletion(completion)

        let stored = try await sut.fetchCompletions(
            checklistItemId: checklistItem.id,
            from: Date(timeIntervalSince1970: 0),
            to: Date(timeIntervalSince1970: 1000)
        )
        #expect(stored == [completion])
    }

    @Test("insertCompletion throws when the parent task is missing")
    func insertCompletionMissingChecklistItem() async throws {
        let sut = try makeSUT()
        let completion = ChecklistItemCompletion(id: UUID(), checklistItemId: UUID(), date: Date(timeIntervalSince1970: 100))

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await sut.insertCompletion(completion)
        }
    }

    @Test("deleteCompletion removes only the matching date")
    func deleteCompletion() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .everyDay)
        try await sut.insert(checklistItem)
        let keep = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100))
        let drop = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 200))
        try await sut.insertCompletion(keep)
        try await sut.insertCompletion(drop)

        try await sut.deleteCompletion(checklistItemId: checklistItem.id, date: drop.date)

        let remaining = try await sut.fetchCompletions(
            checklistItemId: checklistItem.id,
            from: Date(timeIntervalSince1970: 0),
            to: Date(timeIntervalSince1970: 1000)
        )
        #expect(remaining == [keep])
    }

    @Test("fetchCompletions returns only entries within [from, to)")
    func fetchCompletionsRange() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .everyDay)
        try await sut.insert(checklistItem)
        let before = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 50))
        let inRangeA = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 100))
        let inRangeB = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 150))
        let upperBound = ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: Date(timeIntervalSince1970: 200))
        for completion in [before, inRangeA, inRangeB, upperBound] {
            try await sut.insertCompletion(completion)
        }

        let result = try await sut.fetchCompletions(
            checklistItemId: checklistItem.id,
            from: Date(timeIntervalSince1970: 100),
            to: Date(timeIntervalSince1970: 200)
        )

        #expect(result == [inRangeA, inRangeB])
    }

    // MARK: - completedDays(for:upTo:)

    @Test("completedDays normalizes to midnights and spans [createdAt, upTo] inclusive")
    func completedDaysBounds() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .everyDay, createdAt: monday)
        try await sut.insert(checklistItem)
        // Before creation (excluded), mid-day on the upTo day (included), and the day after (excluded).
        try await sut.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday.addingTimeInterval(-3_600))
        )
        try await sut.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday.addingTimeInterval(45_000))
        )
        try await sut.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday.addingTimeInterval(86_400 + 45_000))
        )

        let days = try await sut.completedDays(for: checklistItem, upTo: monday, calendar: gregorian)

        // Only the mid-day completion on `monday` qualifies, normalized to that day's midnight.
        #expect(days == [monday])
    }

    @Test("completedDays returns an empty set when the task has no completions")
    func completedDaysEmpty() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .everyDay, createdAt: monday)
        try await sut.insert(checklistItem)

        #expect(try await sut.completedDays(for: checklistItem, upTo: monday, calendar: gregorian).isEmpty)
    }

    // MARK: - checklistItemsWithCompletedDays(activeOn:)

    // The batched read replaced a per-task `completedDays` call. Pin it to the path it replaced:
    // any divergence in filtering, bucketing or ordering shows up here rather than as drift between
    // the Today list and the widget.
    @Test("checklistItemsWithCompletedDays matches fetchChecklistItems + per-task completedDays")
    func batchedReadMatchesPerChecklistItemPath() async throws {
        let sut = try makeSUT()
        let daily = makeChecklistItem(title: "Daily", schedule: .everyDay, createdAt: monday)
        let mondays = makeChecklistItem(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday)
        try await sut.insert(daily)
        try await sut.insert(mondays)
        for checklistItem in [daily, mondays] {
            try await sut.insertCompletion(
                ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday)
            )
        }

        let batched = try await sut.checklistItemsWithCompletedDays(activeOn: monday, calendar: gregorian)

        let expected = try await sut.fetchChecklistItems(activeOn: monday, calendar: gregorian)
        #expect(batched.map(\.checklistItem) == expected)
        for checklistItem in expected {
            let perChecklistItem = try await sut.completedDays(for: checklistItem, upTo: monday, calendar: gregorian)
            #expect(batched.first { $0.checklistItem.id == checklistItem.id }?.completedDays == perChecklistItem)
        }
    }

    @Test("checklistItemsWithCompletedDays applies the same weekday filter as fetchChecklistItems")
    func batchedReadHonoursSchedule() async throws {
        let sut = try makeSUT()
        try await sut.insert(makeChecklistItem(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday))

        let onMonday = try await sut.checklistItemsWithCompletedDays(activeOn: monday, calendar: gregorian)
        let onFriday = try await sut.checklistItemsWithCompletedDays(activeOn: friday, calendar: gregorian)

        #expect(onMonday.count == 1)
        #expect(onFriday.isEmpty)
    }

    @Test("checklistItemsWithCompletedDays excludes completions after the requested day")
    func batchedReadClampsToRequestedDay() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Daily", schedule: .everyDay, createdAt: monday)
        try await sut.insert(checklistItem)
        let laterInWeek = monday.addingDays(2, in: gregorian)
        try await sut.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday))
        try await sut.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: laterInWeek))

        let entries = try await sut.checklistItemsWithCompletedDays(activeOn: monday, calendar: gregorian)

        #expect(entries.first?.completedDays == [monday])
    }

    // MARK: - allChecklistItemsWithCompletedDays(asOf:)

    // The primitive `checklistItemsWithCompletedDays(activeOn:)` is defined in terms of: same completion
    // window, same exclusions, minus the weekday filter.

    @Test("allChecklistItemsWithCompletedDays returns tasks not scheduled on the requested day")
    func unfilteredReadIgnoresSchedule() async throws {
        let sut = try makeSUT()
        try await sut.insert(makeChecklistItem(title: "Mondays", schedule: .weekdays([.monday]), createdAt: monday))

        let unfiltered = try await sut.allChecklistItemsWithCompletedDays(asOf: friday, calendar: gregorian)

        #expect(unfiltered.map(\.checklistItem.title) == ["Mondays"])
        #expect(try await sut.checklistItemsWithCompletedDays(activeOn: friday, calendar: gregorian).isEmpty)
    }

    @Test("allChecklistItemsWithCompletedDays excludes archived tasks")
    func unfilteredReadExcludesArchived() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", schedule: .everyDay, createdAt: monday)
        try await sut.insert(checklistItem)
        try await sut.archive(id: checklistItem.id, at: monday)

        #expect(try await sut.allChecklistItemsWithCompletedDays(asOf: monday, calendar: gregorian).isEmpty)
    }

    @Test("allChecklistItemsWithCompletedDays excludes completions after the requested day")
    func unfilteredReadClampsToRequestedDay() async throws {
        let sut = try makeSUT()
        let checklistItem = makeChecklistItem(title: "Daily", schedule: .everyDay, createdAt: monday)
        try await sut.insert(checklistItem)
        let laterInWeek = monday.addingDays(2, in: gregorian)
        try await sut.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: monday))
        try await sut.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: laterInWeek))

        let entries = try await sut.allChecklistItemsWithCompletedDays(asOf: monday, calendar: gregorian)

        #expect(entries.first?.completedDays == [monday])
    }

    // MARK: - Helpers

    static let everyScheduleKind: [Schedule] = [
        Schedule(every: 3, .day, from: CalendarDay(year: 2023, month: 12, day: 26)),
        Schedule(every: 2, .week([.monday, .thursday]), from: CalendarDay(year: 2023, month: 12, day: 27)),
        Schedule(every: 1, .month, from: CalendarDay(year: 2023, month: 12, day: 1)),
        Schedule(every: 99, .year, from: CalendarDay(year: 2024, month: 1, day: 1)),
    ]

    /// Pass `container` when the test needs to read the store's rows back through a fresh context.
    private func makeSUT(container: ModelContainer? = nil) throws -> SwiftDataChecklistItemStore {
        let modelContainer = try container ?? ModelContainerFactory.make(inMemory: true)
        return SwiftDataChecklistItemStore(modelContainer: modelContainer)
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
