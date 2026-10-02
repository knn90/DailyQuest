import Testing
import Foundation
import Core
@testable import ChecklistItem

@Suite("LocalChecklistItemEditorService")
struct LocalChecklistItemEditorServiceTests {
    // MARK: - create

    @Test("create persists the task and returns it with a generated id and createdAt")
    func createPersistsChecklistItem() async throws {
        let store = try makeStore()
        let id = UUID()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, id: id, now: day(0), onEvent: recorder.record)

        let draft = ChecklistItemDraft(
            title: "  Read  ",
            details: "Reader",
            schedule: .daily,
            cueTime: DateComponents(hour: 8, minute: 30)
        )
        let created = try await service.create(draft)

        #expect(created.id == id)
        #expect(created.title == "Read") // trimmed
        #expect(created.details == "Reader")
        #expect(created.createdAt == day(0))

        let stored = try #require(try await store.fetchChecklistItems(activeOn: day(0)).first)
        #expect(stored.id == id)
        #expect(stored.title == "Read")
        #expect(recorder.events == [.created(created)])
    }

    @Test("create throws a validation error and persists nothing for an invalid draft")
    func createRejectsInvalidDraft() async throws {
        let store = try makeStore()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        await #expect(throws: ChecklistItemValidationError.emptyTitle) {
            try await service.create(ChecklistItemDraft(title: "   "))
        }
        #expect(try await store.fetchChecklistItems(activeOn: day(0)).isEmpty)
        #expect(recorder.events.isEmpty)
    }

    // MARK: - fetch

    @Test("fetch returns the previously created task")
    func fetchReturnsCreatedChecklistItem() async throws {
        let store = try makeStore()
        let service = makeService(store: store, now: day(0))
        let created = try await service.create(ChecklistItemDraft(title: "Read", schedule: .daily))

        let fetched = try await service.fetch(id: created.id)
        #expect(fetched == created)
    }

    @Test("fetch returns nil when the task does not exist")
    func fetchReturnsNilForMissingChecklistItem() async throws {
        let store = try makeStore()
        let service = makeService(store: store, now: day(0))

        let fetched = try await service.fetch(id: UUID())
        #expect(fetched == nil)
    }

    // MARK: - update

    @Test("update persists changes and emits an updated event")
    func updatePersistsChanges() async throws {
        let store = try makeStore()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)
        let original = try await service.create(ChecklistItemDraft(title: "Read", schedule: .daily))

        let edited = ChecklistItem(
            id: original.id,
            title: "Read more",
            schedule: .weekdays([.monday, .wednesday]),
            createdAt: original.createdAt
        )
        try await service.update(edited)

        let stored = try #require(try await store.fetchChecklistItems(activeOn: day(0)).first)
        #expect(stored.title == "Read more")
        #expect(stored.schedule == .weekdays([.monday, .wednesday]))
        #expect(recorder.events == [.created(original), .updated(edited)])
    }

    @Test("update throws when the task does not exist")
    func updateThrowsForMissingChecklistItem() async throws {
        let store = try makeStore()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        let ghost = ChecklistItem(id: UUID(), title: "Ghost", schedule: .daily, createdAt: day(0))
        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await service.update(ghost)
        }
        #expect(recorder.events.isEmpty)
    }

    // MARK: - archive

    @Test("archive removes the task from active results and emits an archived event")
    func archiveHidesChecklistItem() async throws {
        let store = try makeStore()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)
        let checklistItem = try await service.create(ChecklistItemDraft(title: "Read", schedule: .daily))

        try await service.archive(id: checklistItem.id)

        #expect(try await store.fetchChecklistItems(activeOn: day(0)).isEmpty)
        #expect(recorder.events == [.created(checklistItem), .archived(checklistItem.id)])
    }

    @Test("archive throws when the task does not exist")
    func archiveThrowsForMissingChecklistItem() async throws {
        let store = try makeStore()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await service.archive(id: UUID())
        }
        #expect(recorder.events.isEmpty)
    }

    // MARK: - delete

    @Test("delete removes the task and emits a deleted event")
    func deleteRemovesChecklistItem() async throws {
        let store = try makeStore()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)
        let checklistItem = try await service.create(ChecklistItemDraft(title: "Junk", schedule: .daily))

        try await service.delete(id: checklistItem.id)

        #expect(try await store.fetchChecklistItem(id: checklistItem.id) == nil)
        #expect(recorder.events == [.created(checklistItem), .deleted(checklistItem.id)])
    }

    @Test("delete throws when the task does not exist")
    func deleteThrowsForMissingChecklistItem() async throws {
        let store = try makeStore()
        let recorder = SpyEventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        await #expect(throws: SwiftDataChecklistItemStore.StoreError.checklistItemNotFound) {
            try await service.delete(id: UUID())
        }
        #expect(recorder.events.isEmpty)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataChecklistItemStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataChecklistItemStore(modelContainer: container)
    }

    private func makeService(
        store: SwiftDataChecklistItemStore,
        id: UUID = UUID(),
        now: Date,
        onEvent: @escaping @Sendable (ChecklistItemEditorEvent) -> Void = { _ in }
    ) -> LocalChecklistItemEditorService {
        LocalChecklistItemEditorService(store: store, now: { now }, makeID: { id }, onEvent: onEvent)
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
