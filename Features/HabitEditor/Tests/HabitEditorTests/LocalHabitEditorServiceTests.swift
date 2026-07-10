import Testing
import Foundation
import Core
@testable import HabitEditor

@Suite("LocalHabitEditorService")
struct LocalHabitEditorServiceTests {
    // MARK: - create

    @Test("create persists the habit and returns it with a generated id and createdAt")
    func createPersistsHabit() async throws {
        let store = try makeStore()
        let id = UUID()
        let recorder = EventRecorder()
        let service = makeService(store: store, id: id, now: day(0), onEvent: recorder.record)

        let draft = HabitDraft(
            title: "  Read  ",
            identityTag: "Reader",
            tinyVersion: "One page",
            schedule: .daily,
            cueTime: DateComponents(hour: 8, minute: 30)
        )
        let created = try await service.create(draft)

        #expect(created.id == id)
        #expect(created.title == "Read") // trimmed
        #expect(created.identityTag == "Reader")
        #expect(created.tinyVersion == "One page")
        #expect(created.createdAt == day(0))

        let stored = try #require(try await store.fetchHabits(activeOn: day(0)).first)
        #expect(stored.id == id)
        #expect(stored.title == "Read")
        #expect(recorder.events == [.created(created)])
    }

    @Test("create throws a validation error and persists nothing for an invalid draft")
    func createRejectsInvalidDraft() async throws {
        let store = try makeStore()
        let recorder = EventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        await #expect(throws: HabitValidationError.emptyTitle) {
            try await service.create(HabitDraft(title: "   "))
        }
        #expect(try await store.fetchHabits(activeOn: day(0)).isEmpty)
        #expect(recorder.events.isEmpty)
    }

    // MARK: - fetch

    @Test("fetch returns the previously created habit")
    func fetchReturnsCreatedHabit() async throws {
        let store = try makeStore()
        let service = makeService(store: store, now: day(0))
        let created = try await service.create(HabitDraft(title: "Read", schedule: .daily))

        let fetched = try await service.fetch(id: created.id)
        #expect(fetched == created)
    }

    @Test("fetch returns nil when the habit does not exist")
    func fetchReturnsNilForMissingHabit() async throws {
        let store = try makeStore()
        let service = makeService(store: store, now: day(0))

        let fetched = try await service.fetch(id: UUID())
        #expect(fetched == nil)
    }

    // MARK: - update

    @Test("update persists changes and emits an updated event")
    func updatePersistsChanges() async throws {
        let store = try makeStore()
        let recorder = EventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)
        let original = try await service.create(HabitDraft(title: "Read", schedule: .daily))

        let edited = Habit(
            id: original.id,
            title: "Read more",
            schedule: .weekdays([.monday, .wednesday]),
            createdAt: original.createdAt
        )
        try await service.update(edited)

        let stored = try #require(try await store.fetchHabits(activeOn: day(0)).first)
        #expect(stored.title == "Read more")
        #expect(stored.schedule == .weekdays([.monday, .wednesday]))
        #expect(recorder.events == [.created(original), .updated(edited)])
    }

    @Test("update throws when the habit does not exist")
    func updateThrowsForMissingHabit() async throws {
        let store = try makeStore()
        let recorder = EventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        let ghost = Habit(id: UUID(), title: "Ghost", schedule: .daily, createdAt: day(0))
        await #expect(throws: SwiftDataHabitStore.StoreError.habitNotFound) {
            try await service.update(ghost)
        }
        #expect(recorder.events.isEmpty)
    }

    // MARK: - archive

    @Test("archive removes the habit from active results and emits an archived event")
    func archiveHidesHabit() async throws {
        let store = try makeStore()
        let recorder = EventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)
        let habit = try await service.create(HabitDraft(title: "Read", schedule: .daily))

        try await service.archive(id: habit.id)

        #expect(try await store.fetchHabits(activeOn: day(0)).isEmpty)
        #expect(recorder.events == [.created(habit), .archived(habit.id)])
    }

    @Test("archive throws when the habit does not exist")
    func archiveThrowsForMissingHabit() async throws {
        let store = try makeStore()
        let recorder = EventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        await #expect(throws: SwiftDataHabitStore.StoreError.habitNotFound) {
            try await service.archive(id: UUID())
        }
        #expect(recorder.events.isEmpty)
    }

    // MARK: - delete

    @Test("delete removes the habit and emits a deleted event")
    func deleteRemovesHabit() async throws {
        let store = try makeStore()
        let recorder = EventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)
        let habit = try await service.create(HabitDraft(title: "Junk", schedule: .daily))

        try await service.delete(id: habit.id)

        #expect(try await store.fetchHabit(id: habit.id) == nil)
        #expect(recorder.events == [.created(habit), .deleted(habit.id)])
    }

    @Test("delete throws when the habit does not exist")
    func deleteThrowsForMissingHabit() async throws {
        let store = try makeStore()
        let recorder = EventRecorder()
        let service = makeService(store: store, now: day(0), onEvent: recorder.record)

        await #expect(throws: SwiftDataHabitStore.StoreError.habitNotFound) {
            try await service.delete(id: UUID())
        }
        #expect(recorder.events.isEmpty)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataHabitStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataHabitStore(modelContainer: container)
    }

    private func makeService(
        store: SwiftDataHabitStore,
        id: UUID = UUID(),
        now: Date,
        onEvent: @escaping @Sendable (HabitEditorEvent) -> Void = { _ in }
    ) -> LocalHabitEditorService {
        LocalHabitEditorService(store: store, now: { now }, makeID: { id }, onEvent: onEvent)
    }

    /// 2024-01-01 00:00 UTC.
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}

private final class EventRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [HabitEditorEvent] = []

    var events: [HabitEditorEvent] {
        lock.withLock { storage }
    }

    @Sendable func record(_ event: HabitEditorEvent) {
        lock.withLock { storage.append(event) }
    }
}
