import Testing
import Foundation
import Core
@testable import Habit

@Suite("LocalChecklistItemDetailService")
struct LocalChecklistItemDetailServiceTests {
    @Test("checklistItem(id:) returns the stored checklistItem")
    func fetchesChecklistItem() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(0))
        try await store.insert(checklistItem)
        let service = makeService(store: store)

        #expect(await service.checklistItem(id: checklistItem.id)?.id == checklistItem.id)
    }

    @Test("checklistItem(id:) returns nil for an unknown id")
    func unknownChecklistItemIsNil() async throws {
        let service = makeService(store: try makeStore())

        #expect(await service.checklistItem(id: UUID()) == nil)
    }

    @Test("completions are returned within the range, sorted ascending")
    func completionsSorted() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(0))
        try await store.insert(checklistItem)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(3)))
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(1)))
        let service = makeService(store: store)

        let result = await service.completions(forChecklistItemId: checklistItem.id, from: day(0), to: day(5))
        #expect(result.map(\.date) == [day(1), day(3)])
    }

    @Test("completions de-duplicate to one per calendar day")
    func dedupPerDay() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(0))
        try await store.insert(checklistItem)
        // Two completions on day 2 at different times of day.
        let earlier = day(2).addingTimeInterval(3_600)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: earlier))
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(2).addingTimeInterval(40_000)))
        let service = makeService(store: store)

        let result = await service.completions(forChecklistItemId: checklistItem.id, from: day(0), to: day(5))
        #expect(result.count == 1)
        #expect(result.first?.date == earlier) // earliest of the day survives
    }

    @Test("completions for an unknown task are empty (checklistItemNotFound is swallowed)")
    func unknownChecklistItemCompletionsEmpty() async throws {
        let service = makeService(store: try makeStore())

        #expect(await service.completions(forChecklistItemId: UUID(), from: day(0), to: day(5)).isEmpty)
    }

    @Test("completions are scoped to the requested checklistItem")
    func completionsScopedToChecklistItem() async throws {
        let store = try makeStore()
        let a = makeChecklistItem(createdAt: day(0), title: "A")
        let b = makeChecklistItem(createdAt: day(0), title: "B")
        try await store.insert(a)
        try await store.insert(b)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: a.id, date: day(1)))
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: b.id, date: day(2)))
        let service = makeService(store: store)

        let result = await service.completions(forChecklistItemId: a.id, from: day(0), to: day(5))
        #expect(result.map(\.date) == [day(1)])
    }

    @Test("the range upper bound is exclusive")
    func rangeUpperBoundExclusive() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(0))
        try await store.insert(checklistItem)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(5)))
        let service = makeService(store: store)

        #expect(await service.completions(forChecklistItemId: checklistItem.id, from: day(0), to: day(5)).isEmpty)
    }

    @Test("empty when no completions in range")
    func emptyRange() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(0))
        try await store.insert(checklistItem)
        let service = makeService(store: store)

        #expect(await service.completions(forChecklistItemId: checklistItem.id, from: day(0), to: day(5)).isEmpty)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataChecklistItemStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataChecklistItemStore(modelContainer: container)
    }

    private func makeService(store: SwiftDataChecklistItemStore) -> LocalChecklistItemDetailService {
        LocalChecklistItemDetailService(store: store, calendar: calendar)
    }

    private func makeChecklistItem(createdAt: Date, title: String = "Read") -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: .daily, createdAt: createdAt)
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
