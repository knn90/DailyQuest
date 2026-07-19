import Foundation

/// A habit and the days it was completed, resolved together by
/// `SwiftDataHabitStore.habitsWithCompletedDays(activeOn:)`.
///
/// Carries no SwiftData, so it crosses the store actor's boundary into the Today list and the
/// widget process cleanly.
public struct HabitWithCompletedDays: Sendable, Equatable {
    public let habit: Habit
    /// Normalized to `startOfDay`, from the habit's creation through the requested day inclusive.
    public let completedDays: Set<Date>

    public init(habit: Habit, completedDays: Set<Date>) {
        self.habit = habit
        self.completedDays = completedDays
    }
}
