import Foundation
import SwiftData

@Model
public final class LocalHabitCompletion {
    @Attribute(.unique) public var id: UUID
    public var date: Date
    public var habit: LocalHabit?

    public init(id: UUID, date: Date, habit: LocalHabit? = nil) {
        self.id = id
        self.date = date
        self.habit = habit
    }
}

public extension LocalHabitCompletion {
    convenience init(from completion: HabitCompletion, habit: LocalHabit? = nil) {
        self.init(id: completion.id, date: completion.date, habit: habit)
    }

    func toDomain() -> HabitCompletion {
        HabitCompletion(id: id, habitId: habit?.id ?? UUID(), date: date)
    }
}
