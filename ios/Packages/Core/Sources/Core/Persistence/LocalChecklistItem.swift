import Foundation
import SwiftData

@Model
public final class LocalChecklistItem {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var details: String?
    public var scheduleKindRaw: String
    public var scheduleWeekdays: [Int]
    public var scheduleInterval: Int?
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

    func apply(_ checklistItem: ChecklistItem) {
        title = checklistItem.title
        details = checklistItem.details
        let schedule = checklistItem.schedule
        scheduleKindRaw = ScheduleKind(schedule.unit).rawValue
        scheduleWeekdays = schedule.weekdays.map(\.rawValue).sorted()
        scheduleInterval = schedule.interval
        scheduleStartYear = schedule.startDay.year
        scheduleStartMonth = schedule.startDay.month
        scheduleStartDay = schedule.startDay.day
        cueHour = checklistItem.cueTime?.hour
        cueMinute = checklistItem.cueTime?.minute
        createdAt = checklistItem.createdAt
        archivedAt = checklistItem.archivedAt
    }

    func toDomain(calendar: Calendar = .current) -> ChecklistItem {
        ChecklistItem(
            id: id,
            title: title,
            details: details,
            schedule: schedule(calendar: calendar),
            cueTime: cueTime,
            createdAt: createdAt,
            archivedAt: archivedAt
        )
    }

    private var cueTime: DateComponents? {
        guard let cueHour, let cueMinute else { return nil }
        return DateComponents(hour: cueHour, minute: cueMinute)
    }

    private func schedule(calendar: Calendar) -> Schedule {
        let unit: Schedule.Unit
        switch ScheduleKind(rawValue: scheduleKindRaw) {
        case .week, .legacyWeekdays:
            unit = .week(Set(scheduleWeekdays.compactMap(Weekday.init(rawValue:))))
        case .month:
            unit = .month
        case .year:
            unit = .year
        case .day, nil:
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
