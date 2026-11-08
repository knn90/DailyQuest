enum ScheduleKind: String {
    case day
    case week
    case month
    case year
    case legacyWeekdays = "weekdays"

    init(_ unit: Schedule.Unit) {
        switch unit {
        case .day: self = .day
        case .week: self = .week
        case .month: self = .month
        case .year: self = .year
        }
    }
}
