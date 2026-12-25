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
            .map { (position: $0.offset, item: $0.element, repeating: repeatingRequests(for: $0.element)) }
            .sorted { ($0.repeating.count, $0.position) < ($1.repeating.count, $1.position) }
        for (_, item, repeating) in byTriggerCount {
            if !repeating.isEmpty, repeating.count - 1 <= spare {
                spare -= repeating.count - 1
                requests += repeating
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

        requests += oneOffItems.map { $0.oneOffRequest(at: $0.next, calendar: calendar) }
        requests += leftover.map { $0.item.oneOffRequest(at: $0.date, calendar: calendar) }
        return requests
    }

    private func remindedItems(_ checklistItems: [ChecklistItem]) -> [RemindedItem] {
        checklistItems
            .compactMap { checklistItem in
                guard let cueTime = checklistItem.cueTime.flatMap(CueTime.init),
                      let next = fireDate(of: checklistItem.schedule, at: cueTime, after: now) else { return nil }
                return RemindedItem(checklistItem: checklistItem, cueTime: cueTime, next: next)
            }
            .enumerated()
            .sorted { ($0.element.next, $0.offset) < ($1.element.next, $1.offset) }
            .map(\.element)
    }

    private func repeatingRequests(for item: RemindedItem) -> [ReminderRequest] {
        let schedule = item.checklistItem.schedule
        let start = schedule.startDay
        let triggers: [ReminderRequest.Trigger]
        switch (schedule.unit, schedule.interval) {
        case (.day, 1):
            triggers = [.daily]
        case let (.week(weekdays), 1):
            triggers = weekdays.sorted { $0.rawValue < $1.rawValue }.map { .weekly($0) }
        case let (.month, interval) where Self.repeatingMonthIntervals.contains(interval) && start.day <= Self.latestDayEveryMonthHas:
            if interval == 1 {
                triggers = [.monthly(day: start.day)]
            } else {
                triggers = stride(from: 0, to: 12, by: interval).map {
                    .yearly(month: (start.month - 1 + $0) % 12 + 1, day: start.day)
                }
            }
        case (.year, 1) where !(start.month == 2 && start.day == 29):
            triggers = [.yearly(month: start.month, day: start.day)]
        default:
            return []
        }
        let requests = triggers.map(item.repeatingRequest)
        return firesFirstOnNextReminderDay(requests, item: item) ? requests : []
    }

    private func firesFirstOnNextReminderDay(_ requests: [ReminderRequest], item: RemindedItem) -> Bool {
        let firstFire = requests
            .compactMap { calendar.nextDate(after: now, matching: $0.dateComponents, matchingPolicy: .nextTime) }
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

    private func fireDate(of schedule: Schedule, at cueTime: CueTime, after date: Date) -> Date? {
        var day = calendar.startOfDay(for: date)
        while let occurrence = schedule.nextOccurrence(onOrAfter: day, calendar: calendar) {
            guard let fire = calendar.date(
                bySettingHour: cueTime.hour,
                minute: cueTime.minute,
                second: 0,
                of: occurrence
            ) else { return nil }
            if fire > date { return fire }
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: occurrence) else { return nil }
            day = nextDay
        }
        return nil
    }
}
