import Foundation

public struct ChecklistItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let details: String?
    public let schedule: Schedule
    public let cueTime: DateComponents?
    public let createdAt: Date
    public let archivedAt: Date?

    public init(
        id: UUID,
        title: String,
        details: String? = nil,
        schedule: Schedule,
        cueTime: DateComponents? = nil,
        createdAt: Date,
        archivedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.details = details
        self.schedule = schedule
        self.cueTime = cueTime
        self.createdAt = createdAt
        self.archivedAt = archivedAt
    }
}
