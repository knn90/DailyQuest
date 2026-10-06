import Foundation
import SwiftData

@Model
public final class LocalChecklistItemCompletion {
    @Attribute(.unique) public var id: UUID
    public var date: Date
    public var checklistItem: LocalChecklistItem?

    public init(id: UUID, date: Date, checklistItem: LocalChecklistItem? = nil) {
        self.id = id
        self.date = date
        self.checklistItem = checklistItem
    }
}

public extension LocalChecklistItemCompletion {
    convenience init(from completion: ChecklistItemCompletion, checklistItem: LocalChecklistItem? = nil) {
        self.init(id: completion.id, date: completion.date, checklistItem: checklistItem)
    }

    func toDomain() -> ChecklistItemCompletion {
        ChecklistItemCompletion(id: id, checklistItemId: checklistItem?.id ?? UUID(), date: date)
    }
}
