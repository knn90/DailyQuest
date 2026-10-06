import Foundation

/// A task and the days it was completed, resolved together by
/// `SwiftDataChecklistItemStore.checklistItemsWithCompletedDays(activeOn:)`.
///
/// Carries no SwiftData, so it crosses the store actor's boundary into the Today list and the
/// widget process cleanly.
public struct ChecklistItemWithCompletedDays: Sendable, Equatable {
    public let checklistItem: ChecklistItem
    /// Normalized to `startOfDay`, from the task's creation through the requested day inclusive.
    public let completedDays: Set<Date>

    public init(checklistItem: ChecklistItem, completedDays: Set<Date>) {
        self.checklistItem = checklistItem
        self.completedDays = completedDays
    }
}
