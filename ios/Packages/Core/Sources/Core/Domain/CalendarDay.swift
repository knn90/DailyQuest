import Foundation

/// A day on the calendar as year/month/day, not an instant, so it stays the same day when the
/// device's time zone changes. Components are Gregorian whatever calendar the device uses.
public struct CalendarDay: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day `date` falls on in `calendar`'s time zone.
    public init(_ date: Date, calendar: Calendar = .current) {
        let components = Self.gregorian(in: calendar.timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(year: components.year!, month: components.month!, day: components.day!)
    }

    /// The start of this day in `calendar`'s time zone.
    public func date(in calendar: Calendar = .current) -> Date {
        let date = Self.gregorian(in: calendar.timeZone).date(from: DateComponents(year: year, month: month, day: day))!
        return calendar.startOfDay(for: date)
    }

    public static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    // MARK: - Arithmetic

    func adding(days: Int) -> CalendarDay {
        CalendarDay(Self.utc.date(byAdding: .day, value: days, to: utcDate)!, calendar: Self.utc)
    }

    func days(to other: CalendarDay) -> Int {
        Self.utc.dateComponents([.day], from: utcDate, to: other.utcDate).day!
    }

    func months(to other: CalendarDay) -> Int {
        (other.year - year) * 12 + (other.month - month)
    }

    /// This day `months` months on, on the last day of the month when it has fewer days.
    func adding(months: Int) -> CalendarDay {
        let index = year * 12 + (month - 1) + months
        let year = Int((Double(index) / 12).rounded(.down))
        let month = index - year * 12 + 1
        let firstOfMonth = CalendarDay(year: year, month: month, day: 1).utcDate
        let length = Self.utc.range(of: .day, in: .month, for: firstOfMonth)!.count
        return CalendarDay(year: year, month: month, day: min(day, length))
    }

    var weekday: Weekday {
        Weekday(rawValue: Self.utc.component(.weekday, from: utcDate))!
    }

    private var utcDate: Date { date(in: Self.utc) }

    private static let utc = gregorian(in: TimeZone(identifier: "UTC")!)

    private static func gregorian(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
