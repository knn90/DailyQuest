import Core
import Foundation

public struct LocalHabitEditorService: HabitEditorService {
    private let store: SwiftDataHabitStore
    private let now: @Sendable () -> Date
    private let makeID: @Sendable () -> UUID
    private let onEvent: @Sendable (HabitEditorEvent) -> Void

    public init(
        store: SwiftDataHabitStore,
        now: @escaping @Sendable () -> Date = Date.init,
        makeID: @escaping @Sendable () -> UUID = UUID.init,
        onEvent: @escaping @Sendable (HabitEditorEvent) -> Void = { _ in }
    ) {
        self.store = store
        self.now = now
        self.makeID = makeID
        self.onEvent = onEvent
    }

    public func fetch(id: UUID) async throws -> Habit? {
        try await store.fetchHabit(id: id)
    }

    @discardableResult
    public func create(_ draft: HabitDraft) async throws -> Habit {
        if let error = draft.validationErrors.first {
            throw error
        }
        let habit = Habit(
            id: makeID(),
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            identityTag: draft.identityTag,
            tinyVersion: draft.tinyVersion,
            schedule: draft.schedule,
            cueTime: draft.cueTime,
            createdAt: now()
        )
        try await store.insert(habit)
        onEvent(.created(habit))
        return habit
    }

    public func update(_ habit: Habit) async throws {
        try await store.update(habit)
        onEvent(.updated(habit))
    }

    public func archive(id: UUID) async throws {
        try await store.archive(id: id, at: now())
        onEvent(.archived(id))
    }

    public func delete(id: UUID) async throws {
        try await store.delete(id: id)
        onEvent(.deleted(id))
    }
}
