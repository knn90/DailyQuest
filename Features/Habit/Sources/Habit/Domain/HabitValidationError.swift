import Foundation

public enum HabitValidationError: Error, Equatable, Sendable {
    case emptyTitle
    case titleTooLong
    case noWeekdaySelected
}
