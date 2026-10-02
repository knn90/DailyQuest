import Foundation

public enum HabitValidationError: Error, Equatable, Sendable {
    case emptyTitle
    case titleTooLong
    case noWeekdaySelected

    /// Shown inline under the offending field so a disabled Save says why.
    public var message: String {
        switch self {
        case .emptyTitle:
            return HabitCopy.emptyTitleMessage
        case .titleTooLong:
            return HabitCopy.titleTooLongMessage(maxLength: HabitDraft.titleMaxLength)
        case .noWeekdaySelected:
            return HabitCopy.noWeekdaySelectedMessage
        }
    }
}
