import Foundation

public struct ReminderRequest: Equatable, Sendable {
    public enum Trigger: Equatable, Sendable {
        case repeating(DateComponents)
        case once(DateComponents)
    }

    public let checklistItemId: UUID
    public let title: String
    public let body: String?
    public let trigger: Trigger

    public init(checklistItemId: UUID, title: String, body: String?, trigger: Trigger) {
        self.checklistItemId = checklistItemId
        self.title = title
        self.body = body
        self.trigger = trigger
    }
}
