import Core
import Foundation

public struct LocalChecklistItemEditorService: ChecklistItemEditorService {
    private let store: SwiftDataChecklistItemStore
    private let now: @Sendable () -> Date
    private let makeID: @Sendable () -> UUID
    private let onEvent: @Sendable (ChecklistItemEditorEvent) -> Void

    public init(
        store: SwiftDataChecklistItemStore,
        now: @escaping @Sendable () -> Date = Date.init,
        makeID: @escaping @Sendable () -> UUID = UUID.init,
        onEvent: @escaping @Sendable (ChecklistItemEditorEvent) -> Void = { _ in }
    ) {
        self.store = store
        self.now = now
        self.makeID = makeID
        self.onEvent = onEvent
    }

    public func fetch(id: UUID) async throws -> ChecklistItem? {
        try await store.fetchChecklistItem(id: id)
    }

    @discardableResult
    public func create(_ draft: ChecklistItemDraft) async throws -> ChecklistItem {
        if let error = draft.validationErrors.first {
            throw error
        }
        let checklistItem = ChecklistItem(
            id: makeID(),
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            details: draft.details,
            schedule: draft.schedule,
            cueTime: draft.cueTime,
            createdAt: now()
        )
        try await store.insert(checklistItem)
        onEvent(.created(checklistItem))
        return checklistItem
    }

    public func update(_ checklistItem: ChecklistItem) async throws {
        try await store.update(checklistItem)
        onEvent(.updated(checklistItem))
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
