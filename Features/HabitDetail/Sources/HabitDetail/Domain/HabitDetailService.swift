import Core
import Foundation

/// Read access for the detail screen: the habit itself plus its completions in a date range.
/// The ViewModel self-loads through this, so it only needs a `habitId` to render.
public protocol HabitDetailService: Sendable {
    func habit(id: UUID) async -> Habit?
    func completions(forHabitId id: UUID, from: Date, to: Date) async -> [HabitCompletion]
}
