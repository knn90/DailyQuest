import Core
import Foundation

/// Read access for the detail screen: the task itself plus its completions in a date range.
/// The ViewModel self-loads through this, so it only needs a `checklistItemId` to render.
public protocol ChecklistItemDetailService: Sendable {
    func checklistItem(id: UUID) async -> ChecklistItem?
    func completions(forChecklistItemId id: UUID, from: Date, to: Date) async -> [ChecklistItemCompletion]
}
