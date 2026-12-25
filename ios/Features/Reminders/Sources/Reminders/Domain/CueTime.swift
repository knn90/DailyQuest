import Foundation

public struct CueTime: Equatable, Sendable {
    public let hour: Int
    public let minute: Int

    public init?(hour: Int, minute: Int) {
        guard (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        self.init(validHour: hour, minute: minute)
    }

    init?(_ components: DateComponents) {
        guard let hour = components.hour, let minute = components.minute else { return nil }
        self.init(hour: hour, minute: minute)
    }

    init(of date: Date, in calendar: Calendar) {
        self.init(validHour: calendar.component(.hour, from: date), minute: calendar.component(.minute, from: date))
    }

    private init(validHour hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }
}
