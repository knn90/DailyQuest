import Core
import Foundation

public struct HabitDraft: Equatable, Sendable {
    public static let titleMaxLength = 80

    public var title: String
    public var identityTag: String?
    public var tinyVersion: String?
    public var schedule: Schedule
    public var cueTime: DateComponents?

    public init(
        title: String = "",
        identityTag: String? = nil,
        tinyVersion: String? = nil,
        schedule: Schedule = .daily,
        cueTime: DateComponents? = nil
    ) {
        self.title = title
        self.identityTag = identityTag
        self.tinyVersion = tinyVersion
        self.schedule = schedule
        self.cueTime = cueTime
    }

    public var validationErrors: [HabitValidationError] {
        var errors: [HabitValidationError] = []
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedTitle.isEmpty {
            errors.append(.emptyTitle)
        } else if trimmedTitle.count > Self.titleMaxLength {
            errors.append(.titleTooLong)
        }
        if case .weekdays(let days) = schedule, days.isEmpty {
            errors.append(.noWeekdaySelected)
        }
        return errors
    }

    public var isValid: Bool { validationErrors.isEmpty }
}
