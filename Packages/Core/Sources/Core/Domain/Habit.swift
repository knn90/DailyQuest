import Foundation

public struct Habit: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let identityTag: String?
    public let tinyVersion: String?
    public let schedule: Schedule
    public let cueTime: DateComponents?
    public let createdAt: Date
    public let archivedAt: Date?

    public init(
        id: UUID,
        title: String,
        identityTag: String? = nil,
        tinyVersion: String? = nil,
        schedule: Schedule,
        cueTime: DateComponents? = nil,
        createdAt: Date,
        archivedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.identityTag = identityTag
        self.tinyVersion = tinyVersion
        self.schedule = schedule
        self.cueTime = cueTime
        self.createdAt = createdAt
        self.archivedAt = archivedAt
    }
}
