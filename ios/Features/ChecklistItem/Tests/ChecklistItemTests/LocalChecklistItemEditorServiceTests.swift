import Testing
import Foundation
import Core
@testable import ChecklistItem
import CoreTestSupport

@Suite("LocalChecklistItemEditorService")
struct LocalChecklistItemEditorServiceTests {
    // MARK: - create

    @Test("create persists the task and returns it with a generated id and createdAt")
    func createPersistsChecklistItem() async throws {
        let id = UUID()
        let (sut, store, recorder) = try makeSUT(id: id, now: day(0))
        let draft = ChecklistItemDraft(
            title: "  Read  ",
            details: "Reader",
            schedule: .everyDay,
            cueTime: DateComponents(hour: 8, minute: 30)
        )

        let created = try await sut.create(draft)

        #expect(created.id == id)
        #expect(created.title == "Read") // trimmed
        #expect(created.details == "Reader")
        #expect(created.createdAt == day(0))
        let stored = try #require(try await store.fetchChecklistItems(activeOn: day(0), calendar: calendar).first)
        #expect(stored.id == id)
        #expect(stored.title == "Read")
        #expect(recorder.events == [.created(created)])
    }

    @Test("create throws a validation error and persists nothing for an invalid draft")
    func createRejectsInvalidDraft() async throws {
        let (sut, store, recorder) = try makeSUT(now: day(0))

        await #expect(throws: ChecklistItemValidationError.emptyTitle) {
            try await sut.create(ChecklistItemDraft(title: "   ", schedule: .everyDay))
        }

        #expect(try await store.fetchChecklistItems(activeOn: day(0), calendar: calendar).isEmpty)
        #expect(recorder.events.isEmpty)
    }

    // MARK: - fetch

    @Test("fetch returns the previously created task")
    func fetchReturnsCreatedChecklistItem() async throws {
        let (sut, _, _) = try makeSUT(now: day(0))
        let created = try await sut.create(ChecklistItemDraft(title: "Read", schedule: .everyDay))

        let fetched = try await sut.fetch(id: created.id)

        #expect(fetched == created)
    }

    @Test("fetch returns nil when the task does not exist")
    func fetchReturnsNilForMissingChecklistItem() async throws {
        let (sut, _, _) = try makeSUT(now: day(0))

        let fetched = try await sut.fetch(id: UUID())

        #expect(fetched == nil)
    }

    // MARK: - update

    @Test("update persists changes and emits an updated event")
    func updatePersistsChanges() async throws {
        let (sut, store, recorder) = try makeSUT(now: day(0))
        let original = try await sut.create(ChecklistItemDraft(title: "Read", schedule: .everyDay))
        let edited = ChecklistItem(
            id: original.id,
            title: "Read more",
            schedule: .weekdays([.monday, .wednesday]),
            createdAt: original.createdAt
        )

        try await sut.update(edited)

        let stored = try #require(try await store.fetchChecklistItems(activeOn: day(0), calendar: calendar).first)
        #expect(stored.title == "Read more")
        #expect(stored.schedule == .weekdays([.monday, .wednesday]))
        #expect(recorder.events == [.created(original), .updated(edited)])
    }

    @Test("update throws when the task does not exist")
    func updateThrowsForMissingChecklistItem() async throws {
        let (sut, _, recorder) = try makeSUT(now: day(0))
        let ghost = ChecklistItem(id: UUID(), title: "Ghost", schedule: .everyDay, createdAt: day(0))

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await sut.update(ghost)
        }

        #expect(recorder.events.isEmpty)
    }

    // MARK: - archive

    @Test("archive removes the task from active results and emits an archived event")
    func archiveHidesChecklistItem() async throws {
        let (sut, store, recorder) = try makeSUT(now: day(0))
        let checklistItem = try await sut.create(ChecklistItemDraft(title: "Read", schedule: .everyDay))

        try await sut.archive(id: checklistItem.id)

        #expect(try await store.fetchChecklistItems(activeOn: day(0), calendar: calendar).isEmpty)
        #expect(recorder.events == [.created(checklistItem), .archived(checklistItem.id)])
    }

    @Test("archive throws when the task does not exist")
    func archiveThrowsForMissingChecklistItem() async throws {
        let (sut, _, recorder) = try makeSUT(now: day(0))

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await sut.archive(id: UUID())
        }

        #expect(recorder.events.isEmpty)
    }

    // MARK: - delete

    @Test("delete removes the task and emits a deleted event")
    func deleteRemovesChecklistItem() async throws {
        let (sut, store, recorder) = try makeSUT(now: day(0))
        let checklistItem = try await sut.create(ChecklistItemDraft(title: "Junk", schedule: .everyDay))

        try await sut.delete(id: checklistItem.id)

        #expect(try await store.fetchChecklistItem(id: checklistItem.id) == nil)
        #expect(recorder.events == [.created(checklistItem), .deleted(checklistItem.id)])
    }

    @Test("delete throws when the task does not exist")
    func deleteThrowsForMissingChecklistItem() async throws {
        let (sut, _, recorder) = try makeSUT(now: day(0))

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await sut.delete(id: UUID())
        }

        #expect(recorder.events.isEmpty)
    }

    // MARK: - Helpers

    private func makeSUT(
        id: UUID = UUID(),
        now: Date
    ) throws -> (sut: LocalChecklistItemEditorService, store: SwiftDataChecklistItemStore, recorder: SpyEventRecorder) {
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataChecklistItemStore(modelContainer: container)
        let recorder = SpyEventRecorder()
        let sut = LocalChecklistItemEditorService(store: store, now: { now }, makeID: { id }, onEvent: recorder.record)
        return (sut, store, recorder)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// 2024-01-01 00:00 UTC.
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}

private final class SpyEventRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [ChecklistItemEditorEvent] = []

    var events: [ChecklistItemEditorEvent] {
        lock.withLock { storage }
    }

    @Sendable func record(_ event: ChecklistItemEditorEvent) {
        lock.withLock { storage.append(event) }
    }
}
