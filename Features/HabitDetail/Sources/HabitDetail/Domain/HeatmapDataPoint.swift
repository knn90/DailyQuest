import Foundation

/// One day in the heatmap grid. For MVP `intensity` is binary (0 = not done, 1 = done);
/// `isScheduled` lets the view dim days the habit isn't due.
public struct HeatmapDataPoint: Identifiable, Equatable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let intensity: Double
    public let isScheduled: Bool

    public init(date: Date, intensity: Double, isScheduled: Bool) {
        self.date = date
        self.intensity = intensity
        self.isScheduled = isScheduled
    }
}
