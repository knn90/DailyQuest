public extension ScheduleInterval {
    var summary: String {
        Self.summary(count: count, unit: unit)
    }

    /// Shared by the editor and Today so a Schedule reads the same on both.
    static func summary(count: Int, unit: Unit) -> String {
        count == 1 ? "Every \(unit.rawValue)" : "Every \(count) \(unit.rawValue)s"
    }
}
