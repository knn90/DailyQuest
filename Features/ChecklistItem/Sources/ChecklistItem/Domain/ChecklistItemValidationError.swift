import Foundation

public enum ChecklistItemValidationError: Error, Equatable, Sendable {
    case emptyTitle
    case titleTooLong
    case noWeekdaySelected

    /// Shown inline under the offending field so a disabled Save says why.
    public var message: String {
        switch self {
        case .emptyTitle:
            return ChecklistItemCopy.emptyTitleMessage
        case .titleTooLong:
            return ChecklistItemCopy.titleTooLongMessage(maxLength: ChecklistItemDraft.titleMaxLength)
        case .noWeekdaySelected:
            return ChecklistItemCopy.noWeekdaySelectedMessage
        }
    }
}
