import Foundation

public struct ChecklistItemCompletion: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let checklistItemId: UUID
    public let date: Date

    public init(id: UUID, checklistItemId: UUID, date: Date) {
        self.id = id
        self.checklistItemId = checklistItemId
        self.date = date
    }
}
