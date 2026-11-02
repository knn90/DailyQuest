import Foundation

/// A Schedule that repeats every `count` weeks, months or years from `startDay`.
/// `startDay` is a calendar day (year, month, day) rather than an instant, so occurrences stay on
/// the same date when the device changes time zone.
public struct ScheduleInterval: Equatable, Sendable {
    public enum Unit: String, CaseIterable, Sendable {
        case week
        case month
        case year
    }

    public static let countRange = 1...99

    public let count: Int
    public let unit: Unit
    public let startDay: DateComponents

    public init(count: Int, unit: Unit, startDay: DateComponents) {
        self.count = count
        self.unit = unit
        self.startDay = startDay
    }

    /// Each occurrence is computed from the start day, so a month-end start clamps to shorter
    /// months (Jan 31 → Feb 28 → Mar 31) without drifting.
    public func occurs(on day: Date, calendar: Calendar = .current) -> Bool {
        guard let start = firstDay(calendar: calendar) else { return false }
        let target = calendar.startOfDay(for: day)
        guard target >= start else { return false }

        switch unit {
        case .week:
            let days = calendar.dateComponents([.day], from: start, to: target).day ?? 0
            return days.isMultiple(of: 7 * count)
        case .month, .year:
            let months = monthsBetween(start, target, calendar: calendar)
            guard months.isMultiple(of: monthsPerStep) else { return false }
            return calendar.date(byAdding: .month, value: months, to: start) == target
        }
    }

    /// The next `limit` occurrences on or after `day`, earliest first, as start-of-day dates.
    public func occurrences(onOrAfter day: Date, limit: Int, calendar: Calendar = .current) -> [Date] {
        guard let start = firstDay(calendar: calendar) else { return [] }
        let earliest = calendar.startOfDay(for: day)
        var found: [Date] = []
        var step = 0
        while found.count < limit, let occurrence = occurrence(step, from: start, calendar: calendar) {
            if occurrence >= earliest {
                found.append(occurrence)
            }
            step += 1
        }
        return found
    }

    private var monthsPerStep: Int {
        unit == .year ? count * 12 : count
    }

    private func firstDay(calendar: Calendar) -> Date? {
        calendar.date(from: startDay).map(calendar.startOfDay(for:))
    }

    private func occurrence(_ step: Int, from start: Date, calendar: Calendar) -> Date? {
        switch unit {
        case .week:
            calendar.date(byAdding: .day, value: step * count * 7, to: start)
        case .month, .year:
            calendar.date(byAdding: .month, value: step * monthsPerStep, to: start)
        }
    }

    private func monthsBetween(_ start: Date, _ end: Date, calendar: Calendar) -> Int {
        let from = calendar.dateComponents([.year, .month], from: start)
        let to = calendar.dateComponents([.year, .month], from: end)
        return ((to.year ?? 0) - (from.year ?? 0)) * 12 + (to.month ?? 0) - (from.month ?? 0)
    }
}
