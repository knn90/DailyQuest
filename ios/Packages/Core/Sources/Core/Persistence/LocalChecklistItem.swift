import Foundation
import SwiftData

@Model
public final class LocalChecklistItem {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var details: String?
    public var scheduleKindRaw: String
    public var scheduleWeekdays: [Int]
    public var cueHour: Int?
    public var cueMinute: Int?
    public var createdAt: Date
    public var archivedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \LocalChecklistItemCompletion.checklistItem)
    public var completions: [LocalChecklistItemCompletion] = []

    public init(
        id: UUID,
        title: String,
        details: String? = nil,
        scheduleKindRaw: String,
        scheduleWeekdays: [Int] = [],
        cueHour: Int? = nil,
        cueMinute: Int? = nil,
        createdAt: Date,
        archivedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.details = details
        self.scheduleKindRaw = scheduleKindRaw
        self.scheduleWeekdays = scheduleWeekdays
        self.cueHour = cueHour
        self.cueMinute = cueMinute
        self.createdAt = createdAt
        self.archivedAt = archivedAt
    }
}

public extension LocalChecklistItem {
    convenience init(from checklistItem: ChecklistItem) {
        let kind: String
        let weekdays: [Int]
        switch checklistItem.schedule {
        case .daily:
            kind = "daily"
            weekdays = []
        case .weekdays(let set):
            kind = "weekdays"
            weekdays = set.map(\.rawValue).sorted()
        }
        self.init(
            id: checklistItem.id,
            title: checklistItem.title,
            details: checklistItem.details,
            scheduleKindRaw: kind,
            scheduleWeekdays: weekdays,
            cueHour: checklistItem.cueTime?.hour,
            cueMinute: checklistItem.cueTime?.minute,
            createdAt: checklistItem.createdAt,
            archivedAt: checklistItem.archivedAt
        )
    }

    func toDomain() -> ChecklistItem {
        let schedule: Schedule
        switch scheduleKindRaw {
        case "weekdays":
            schedule = .weekdays(Set(scheduleWeekdays.compactMap(Weekday.init(rawValue:))))
        default:
            schedule = .daily
        }
        let cue: DateComponents? = (cueHour != nil || cueMinute != nil)
            ? DateComponents(hour: cueHour, minute: cueMinute)
            : nil
        return ChecklistItem(
            id: id,
            title: title,
            details: details,
            schedule: schedule,
            cueTime: cue,
            createdAt: createdAt,
            archivedAt: archivedAt
        )
    }
}
