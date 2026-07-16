import Foundation

/// Reads the shared store into a `WidgetSnapshot`. Mirrors `LocalTodayService.todaysHabits()`'s
/// fetch shape (same `fetchHabits(activeOn:)` filter, same completion bucketing, same
/// `StreakCalculator`) so the widget and the in-app Today list stay in agreement, but produces the
/// compact widget value instead of the richer `TodayHabit`. Kept in Core so the whole read path is
/// unit-testable against an in-memory container without pulling in the Today feature module.
public struct WidgetSnapshotReader: Sendable {
    private let store: SwiftDataHabitStore
    private let calendar: Calendar
    private let streakCalculator = StreakCalculator()

    public init(store: SwiftDataHabitStore, calendar: Calendar = .current) {
        self.store = store
        self.calendar = calendar
    }

    /// Today's scheduled habits (with completion) plus the max per-habit current streak, as of `now`.
    /// Degrades to an empty snapshot on any store error so the widget never crashes its process.
    public func snapshot(asOf now: Date) async -> WidgetSnapshot {
        let today = calendar.startOfDay(for: now)
        guard let habits = try? await store.fetchHabits(activeOn: today, calendar: calendar) else {
            return WidgetSnapshot(currentStreak: 0, habits: [])
        }

        var widgetHabits: [WidgetHabit] = []
        var maxStreak = 0
        for habit in habits.sorted(by: Self.displayOrder) {
            let completedDays = await completedDays(for: habit, upTo: today)
            let streak = streakCalculator.currentStreak(
                completedDays: completedDays,
                schedule: habit.schedule,
                asOf: today,
                createdAt: habit.createdAt,
                calendar: calendar
            )
            maxStreak = max(maxStreak, streak)
            widgetHabits.append(
                WidgetHabit(id: habit.id, title: habit.title, isCompletedToday: completedDays.contains(today))
            )
        }
        return WidgetSnapshot(currentStreak: maxStreak, habits: widgetHabits)
    }

    private func completedDays(for habit: Habit, upTo today: Date) async -> Set<Date> {
        let from = calendar.startOfDay(for: habit.createdAt)
        let to = today.addingDays(1, in: calendar)
        guard let completions = try? await store.fetchCompletions(habitId: habit.id, from: from, to: to) else {
            return []
        }
        return Set(completions.map { calendar.startOfDay(for: $0.date) })
    }

    /// Same ordering as Today: earliest cue time first, untimed last, then title.
    private static func displayOrder(_ lhs: Habit, _ rhs: Habit) -> Bool {
        let lhsMinutes = cueMinutes(lhs.cueTime)
        let rhsMinutes = cueMinutes(rhs.cueTime)
        if lhsMinutes != rhsMinutes { return lhsMinutes < rhsMinutes }
        return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
    }

    private static func cueMinutes(_ cue: DateComponents?) -> Int {
        guard let cue, let hour = cue.hour else { return .max }
        return hour * 60 + (cue.minute ?? 0)
    }
}
