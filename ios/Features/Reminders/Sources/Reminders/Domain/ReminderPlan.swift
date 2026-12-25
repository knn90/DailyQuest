import Core
import Foundation

struct ReminderPlan {
    static let budget = 49
    private static let repeatingMonthIntervals: Set<Int> = [1, 2, 3, 4, 6, 12]
    private static let latestDayEveryMonthHas = 28

    private let now: Date
    private let calendar: Calendar

    init(now: Date, timeZone: TimeZone) {
        self.now = now
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        self.calendar = calendar
    }

    func requests(for checklistItems: [ChecklistItem]) -> [ReminderRequest] {
        let reminded = Array(remindedItems(checklistItems).prefix(Self.budget))
        var spare = Self.budget - reminded.count
        var requests: [ReminderRequest] = []
        var oneOffItems: [RemindedItem] = []

        let byTriggerCount = reminded
            .enumerated()
            .map { (position: $0.offset, item: $0.element, triggers: repeatingTriggers(for: $0.element)) }
            .sorted { ($0.triggers.count, $0.position) < ($1.triggers.count, $1.position) }
        for (_, item, triggers) in byTriggerCount {
            if !triggers.isEmpty, triggers.count - 1 <= spare {
                spare -= triggers.count - 1
                requests += triggers.map { item.request(.repeating($0)) }
            } else {
                oneOffItems.append(item)
            }
        }

        let leftover = oneOffItems
            .enumerated()
            .flatMap { position, item in
                fireDates(of: item, after: item.next, limit: spare).map { (position: position, item: item, date: $0) }
            }
            .sorted { ($0.date, $0.position) < ($1.date, $1.position) }
            .prefix(spare)

        requests += oneOffItems.map { $0.request(.once(oneOffComponents(at: $0.next))) }
        requests += leftover.map { $0.item.request(.once(oneOffComponents(at: $0.date))) }
        return requests
    }

    private func remindedItems(_ checklistItems: [ChecklistItem]) -> [RemindedItem] {
        checklistItems
            .compactMap { checklistItem in
                guard let cueTime = checklistItem.cueTime,
                      let next = fireDate(of: checklistItem.schedule, at: cueTime, after: now) else { return nil }
                return RemindedItem(checklistItem: checklistItem, cueTime: cueTime, next: next)
            }
            .enumerated()
            .sorted { ($0.element.next, $0.offset) < ($1.element.next, $1.offset) }
            .map(\.element)
    }

    private func repeatingTriggers(for item: RemindedItem) -> [DateComponents] {
        let schedule = item.checklistItem.schedule
        let start = schedule.startDay
        let triggers: [DateComponents]
        switch (schedule.unit, schedule.interval) {
        case (.day, 1):
            triggers = [repeatingComponents(item.cueTime)]
        case let (.week(weekdays), 1):
            triggers = weekdays
                .sorted { $0.rawValue < $1.rawValue }
                .map { repeatingComponents(item.cueTime, weekday: $0.rawValue) }
        case let (.month, interval) where Self.repeatingMonthIntervals.contains(interval) && start.day <= Self.latestDayEveryMonthHas:
            if interval == 1 {
                triggers = [repeatingComponents(item.cueTime, day: start.day)]
            } else {
                triggers = stride(from: 0, to: 12, by: interval).map {
                    repeatingComponents(item.cueTime, month: (start.month - 1 + $0) % 12 + 1, day: start.day)
                }
            }
        case (.year, 1) where !(start.month == 2 && start.day == 29):
            triggers = [repeatingComponents(item.cueTime, month: start.month, day: start.day)]
        default:
            return []
        }
        return firesFirstOnNextReminderDay(triggers, item: item) ? triggers : []
    }

    private func firesFirstOnNextReminderDay(_ triggers: [DateComponents], item: RemindedItem) -> Bool {
        let firstFire = triggers
            .compactMap { calendar.nextDate(after: now, matching: $0, matchingPolicy: .nextTime) }
            .min()
        return firstFire.map { calendar.isDate($0, inSameDayAs: item.next) } ?? false
    }

    private func fireDates(of item: RemindedItem, after date: Date, limit: Int) -> [Date] {
        var dates: [Date] = []
        var cursor = date
        while dates.count < limit, let next = fireDate(of: item.checklistItem.schedule, at: item.cueTime, after: cursor) {
            dates.append(next)
            cursor = next
        }
        return dates
    }

    private func fireDate(of schedule: Schedule, at cueTime: DateComponents, after date: Date) -> Date? {
        var day = calendar.startOfDay(for: date)
        while let occurrence = schedule.nextOccurrence(onOrAfter: day, calendar: calendar) {
            guard let fire = calendar.date(
                bySettingHour: cueTime.hour ?? 0,
                minute: cueTime.minute ?? 0,
                second: 0,
                of: occurrence
            ) else { return nil }
            if fire > date { return fire }
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: occurrence) else { return nil }
            day = nextDay
        }
        return nil
    }

    private func repeatingComponents(_ cueTime: DateComponents, month: Int? = nil, day: Int? = nil, weekday: Int? = nil) -> DateComponents {
        DateComponents(
            calendar: triggerCalendar,
            month: month,
            day: day,
            hour: cueTime.hour,
            minute: cueTime.minute,
            weekday: weekday
        )
    }

    private func oneOffComponents(at date: Date) -> DateComponents {
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        components.calendar = triggerCalendar
        return components
    }

    private var triggerCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }
}
