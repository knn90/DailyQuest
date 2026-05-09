import Foundation
import SwiftData

@Model
public final class LocalHabit {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var identityTag: String?
    public var tinyVersion: String?
    public var scheduleKindRaw: String
    public var scheduleWeekdays: [Int]
    public var cueHour: Int?
    public var cueMinute: Int?
    public var createdAt: Date
    public var archivedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \LocalHabitCompletion.habit)
    public var completions: [LocalHabitCompletion] = []

    public init(
        id: UUID,
        title: String,
        identityTag: String? = nil,
        tinyVersion: String? = nil,
        scheduleKindRaw: String,
        scheduleWeekdays: [Int] = [],
        cueHour: Int? = nil,
        cueMinute: Int? = nil,
        createdAt: Date,
        archivedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.identityTag = identityTag
        self.tinyVersion = tinyVersion
        self.scheduleKindRaw = scheduleKindRaw
        self.scheduleWeekdays = scheduleWeekdays
        self.cueHour = cueHour
        self.cueMinute = cueMinute
        self.createdAt = createdAt
        self.archivedAt = archivedAt
    }
}

public extension LocalHabit {
    convenience init(from habit: Habit) {
        let kind: String
        let weekdays: [Int]
        switch habit.schedule {
        case .daily:
            kind = "daily"
            weekdays = []
        case .weekdays(let set):
            kind = "weekdays"
            weekdays = set.map(\.rawValue).sorted()
        }
        self.init(
            id: habit.id,
            title: habit.title,
            identityTag: habit.identityTag,
            tinyVersion: habit.tinyVersion,
            scheduleKindRaw: kind,
            scheduleWeekdays: weekdays,
            cueHour: habit.cueTime?.hour,
            cueMinute: habit.cueTime?.minute,
            createdAt: habit.createdAt,
            archivedAt: habit.archivedAt
        )
    }

    func toDomain() -> Habit {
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
        return Habit(
            id: id,
            title: title,
            identityTag: identityTag,
            tinyVersion: tinyVersion,
            schedule: schedule,
            cueTime: cue,
            createdAt: createdAt,
            archivedAt: archivedAt
        )
    }
}
