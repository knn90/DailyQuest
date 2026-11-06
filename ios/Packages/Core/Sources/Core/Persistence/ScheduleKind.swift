/// The stored `scheduleKindRaw` values. Tasks stored before Schedules repeated every N units still
/// hold `"daily"` or `"weekdays"`: `"weekdays"` reads as `week`, and `"daily"`, like any value not
/// listed here, falls through to every 1 day.
enum ScheduleKind {
    static let day = "day"
    static let week = "week"
    static let month = "month"
    static let year = "year"
    static let legacyWeekdays = "weekdays"
}
