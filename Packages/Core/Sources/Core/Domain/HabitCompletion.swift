import Foundation

public struct HabitCompletion: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let habitId: UUID
    public let date: Date

    public init(id: UUID, habitId: UUID, date: Date) {
        self.id = id
        self.habitId = habitId
        self.date = date
    }
}
