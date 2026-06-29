import Core
import Foundation

/// Thin reader over `SwiftDataHabitStore`. Computation (streaks, heatmap) lives in the ViewModel;
/// this only fetches the habit and its completions, normalised to one per calendar day.
public struct LocalHabitDetailService: HabitDetailService {
    private let store: SwiftDataHabitStore
    private let calendar: Calendar

    public init(store: SwiftDataHabitStore, calendar: Calendar = .current) {
        self.store = store
        self.calendar = calendar
    }

    public func habit(id: UUID) async -> Habit? {
        try? await store.fetchHabit(id: id)
    }

    public func completions(forHabitId id: UUID, from: Date, to: Date) async -> [HabitCompletion] {
        guard let raw = try? await store.fetchCompletions(habitId: id, from: from, to: to) else {
            return []
        }
        // `store.fetchCompletions` already returns ascending, so the first completion seen for a
        // day is the earliest — keep it and drop later same-day duplicates.
        var seenDays = Set<Date>()
        var result: [HabitCompletion] = []
        for completion in raw {
            let day = calendar.startOfDay(for: completion.date)
            if seenDays.insert(day).inserted {
                result.append(completion)
            }
        }
        return result
    }
}
