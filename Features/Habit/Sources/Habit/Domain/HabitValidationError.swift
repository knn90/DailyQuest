import Foundation

public enum HabitValidationError: Error, Equatable, Sendable {
    case emptyTitle
    case titleTooLong
    case noWeekdaySelected

    /// Shown inline under the offending field so a disabled Save says why.
    public var message: String {
        switch self {
        case .emptyTitle:
            return "Give the habit a title."
        case .titleTooLong:
            return "Keep the title to \(HabitDraft.titleMaxLength) characters or fewer."
        case .noWeekdaySelected:
            return "Pick at least one day."
        }
    }
}
