import Core
import Foundation

public protocol ChecklistItemEditorService: Sendable {
    func fetch(id: UUID) async throws -> ChecklistItem?
    @discardableResult
    func create(_ draft: ChecklistItemDraft) async throws -> ChecklistItem
    func update(_ checklistItem: ChecklistItem) async throws
    func archive(id: UUID) async throws
    func delete(id: UUID) async throws
}
