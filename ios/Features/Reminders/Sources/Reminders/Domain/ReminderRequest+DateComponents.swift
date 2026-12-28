import Foundation

extension ReminderRequest {
    var repeats: Bool {
        if case .once = trigger { false } else { true }
    }

    var dateComponents: DateComponents {
        var components = DateComponents(hour: cueTime.hour, minute: cueTime.minute)
        switch trigger {
        case .daily:
            break
        case let .weekly(weekday):
            components.weekday = weekday.rawValue
        case let .monthly(day):
            components.day = day
        case let .yearly(month, day):
            components.month = month
            components.day = day
        case let .once(day):
            components.year = day.year
            components.month = day.month
            components.day = day.day
        }
        return components
    }
}
