import Foundation
import SwiftData

@Model
public final class LocalChecklistItem {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var details: String?
    public var scheduleKindRaw: String
    public var scheduleWeekdays: [Int]
    /// N in every N units; `nil` on a Task stored before it existed.
    public var scheduleInterval: Int?
    /// Start day as a calendar day; `nil` on a Task stored before it existed.
    public var scheduleStartYear: Int?
    public var scheduleStartMonth: Int?
    public var scheduleStartDay: Int?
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
        self.init(id: checklistItem.id, title: checklistItem.title, scheduleKindRaw: "", createdAt: checklistItem.createdAt)
        apply(checklistItem)
    }

    /// Writes every field of `checklistItem` but its id: the one Schedule-to-fields mapping, shared by
    /// insert and update.
    func apply(_ checklistItem: ChecklistItem) {
        title = checklistItem.title
        details = checklistItem.details
        let schedule = checklistItem.schedule
        switch schedule.unit {
        case .day:
            scheduleKindRaw = ScheduleKind.day
            scheduleWeekdays = []
        case .week(let days):
            scheduleKindRaw = ScheduleKind.week
            scheduleWeekdays = days.map(\.rawValue).sorted()
        case .month:
            scheduleKindRaw = ScheduleKind.month
            scheduleWeekdays = []
        case .year:
            scheduleKindRaw = ScheduleKind.year
            scheduleWeekdays = []
        }
        scheduleInterval = schedule.interval
        scheduleStartYear = schedule.startDay.year
        scheduleStartMonth = schedule.startDay.month
        scheduleStartDay = schedule.startDay.day
        cueHour = checklistItem.cueTime?.hour
        cueMinute = checklistItem.cueTime?.minute
        createdAt = checklistItem.createdAt
        archivedAt = checklistItem.archivedAt
    }

    /// A Task stored before Schedules repeated every N units has no interval or Start day: it reads
    /// as every 1 day or every 1 week from the day it was created in `calendar`.
    func toDomain(calendar: Calendar = .current) -> ChecklistItem {
        let cue: DateComponents? = (cueHour != nil || cueMinute != nil)
            ? DateComponents(hour: cueHour, minute: cueMinute)
            : nil
        return ChecklistItem(
            id: id,
            title: title,
            details: details,
            schedule: schedule(calendar: calendar),
            cueTime: cue,
            createdAt: createdAt,
            archivedAt: archivedAt
        )
    }

    private func schedule(calendar: Calendar) -> Schedule {
        let unit: Schedule.Unit
        switch scheduleKindRaw {
        case ScheduleKind.week, ScheduleKind.legacyWeekdays:
            unit = .week(Set(scheduleWeekdays.compactMap(Weekday.init(rawValue:))))
        case ScheduleKind.month:
            unit = .month
        case ScheduleKind.year:
            unit = .year
        default:
            unit = .day
        }
        let startDay: CalendarDay
        if let year = scheduleStartYear, let month = scheduleStartMonth, let day = scheduleStartDay {
            startDay = CalendarDay(year: year, month: month, day: day)
        } else {
            startDay = CalendarDay(createdAt, calendar: calendar)
        }
        return Schedule(every: scheduleInterval ?? 1, unit, from: startDay)
    }
}

/// The stored `scheduleKindRaw` values. `daily` and `weekdays` are what Tasks stored before
/// Schedules repeated every N units still hold.
private enum ScheduleKind {
    static let day = "day"
    static let week = "week"
    static let month = "month"
    static let year = "year"
    static let legacyWeekdays = "weekdays"
}
