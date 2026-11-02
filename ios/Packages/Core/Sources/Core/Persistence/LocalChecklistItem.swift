import Foundation
import SwiftData

@Model
public final class LocalChecklistItem {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var details: String?
    public var scheduleKindRaw: String
    public var scheduleWeekdays: [Int]
    public var scheduleIntervalCount: Int?
    public var scheduleIntervalUnitRaw: String?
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
        self.init(
            id: checklistItem.id,
            title: checklistItem.title,
            details: checklistItem.details,
            scheduleKindRaw: "daily",
            cueHour: checklistItem.cueTime?.hour,
            cueMinute: checklistItem.cueTime?.minute,
            createdAt: checklistItem.createdAt,
            archivedAt: checklistItem.archivedAt
        )
        apply(checklistItem.schedule)
    }

    func apply(_ schedule: Schedule) {
        var interval: ScheduleInterval?
        switch schedule {
        case .daily:
            scheduleKindRaw = "daily"
            scheduleWeekdays = []
        case .weekdays(let days):
            scheduleKindRaw = "weekdays"
            scheduleWeekdays = days.map(\.rawValue).sorted()
        case .interval(let value):
            scheduleKindRaw = "interval"
            scheduleWeekdays = []
            interval = value
        }
        scheduleIntervalCount = interval?.count
        scheduleIntervalUnitRaw = interval?.unit.rawValue
        scheduleStartYear = interval?.startDay.year
        scheduleStartMonth = interval?.startDay.month
        scheduleStartDay = interval?.startDay.day
    }

    func toDomain() -> ChecklistItem {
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

    private var schedule: Schedule {
        switch scheduleKindRaw {
        case "weekdays":
            return .weekdays(Set(scheduleWeekdays.compactMap(Weekday.init(rawValue:))))
        case "interval":
            guard let scheduleIntervalCount,
                  let unit = scheduleIntervalUnitRaw.flatMap(ScheduleInterval.Unit.init(rawValue:)) else {
                return .daily
            }
            let startDay = DateComponents(year: scheduleStartYear, month: scheduleStartMonth, day: scheduleStartDay)
            return .interval(ScheduleInterval(count: scheduleIntervalCount, unit: unit, startDay: startDay))
        default:
            return .daily
        }
    }
}
