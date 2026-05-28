import Core
import Foundation

public struct LocalTodayService: TodayService {
    private let store: SwiftDataHabitStore
    private let calendar: Calendar
    private let now: @Sendable () -> Date

    public init(
        store: SwiftDataHabitStore,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.store = store
        self.calendar = calendar
        self.now = now
    }

    public func todaysHabits() async -> [TodayHabit] {
        let today = calendar.startOfDay(for: now())
        guard let habits = try? await store.fetchHabits(activeOn: today, calendar: calendar) else {
            return []
        }
        var result: [TodayHabit] = []
        for habit in habits {
            let completedDays = await completedDays(for: habit, upTo: today)
            result.append(
                TodayHabit(
                    id: habit.id,
                    title: habit.title,
                    cueTime: habit.cueTime,
                    isCompletedToday: completedDays.contains(today),
                    currentStreak: streak(for: habit, today: today, completedDays: completedDays),
                    missedYesterday: missedYesterday(for: habit, today: today, completedDays: completedDays)
                )
            )
        }
        return result.sorted(by: Self.todaysOrder)
    }

    private static func todaysOrder(_ lhs: TodayHabit, _ rhs: TodayHabit) -> Bool {
        let lhsMinutes = cueMinutes(lhs.cueTime)
        let rhsMinutes = cueMinutes(rhs.cueTime)
        if lhsMinutes != rhsMinutes { return lhsMinutes < rhsMinutes }
        return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
    }

    private static func cueMinutes(_ cue: DateComponents?) -> Int {
        guard let cue, let hour = cue.hour else { return .max }
        return hour * 60 + (cue.minute ?? 0)
    }

    public func toggleCompletion(habitId: UUID) async {
        let today = calendar.startOfDay(for: now())
        let tomorrow = today.addingDays(1, in: calendar)
        guard let existing = try? await store.fetchCompletions(habitId: habitId, from: today, to: tomorrow) else {
            return
        }
        if existing.isEmpty {
            try? await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habitId, date: today))
        } else {
            for completion in existing {
                try? await store.deleteCompletion(habitId: habitId, date: completion.date)
            }
        }
    }

    private func completedDays(for habit: Habit, upTo today: Date) async -> Set<Date> {
        let from = calendar.startOfDay(for: habit.createdAt)
        let to = today.addingDays(1, in: calendar)
        guard let completions = try? await store.fetchCompletions(habitId: habit.id, from: from, to: to) else {
            return []
        }
        return Set(completions.map { calendar.startOfDay(for: $0.date) })
    }

    private func streak(for habit: Habit, today: Date, completedDays: Set<Date>) -> Int {
        let earliest = calendar.startOfDay(for: habit.createdAt)
        var day = today
        var streak = 0
        while day >= earliest {
            if isScheduled(habit, on: day) {
                if completedDays.contains(day) {
                    streak += 1
                } else if day != today {
                    // Today is still in progress, so an incomplete today does not break the streak.
                    break
                }
            }
            day = day.addingDays(-1, in: calendar)
        }
        return streak
    }

    private func missedYesterday(for habit: Habit, today: Date, completedDays: Set<Date>) -> Bool {
        let yesterday = today.addingDays(-1, in: calendar)
        guard yesterday >= calendar.startOfDay(for: habit.createdAt) else { return false }
        return isScheduled(habit, on: yesterday) && !completedDays.contains(yesterday)
    }

    private func isScheduled(_ habit: Habit, on day: Date) -> Bool {
        switch habit.schedule {
        case .daily:
            return true
        case .weekdays(let days):
            let weekday = calendar.component(.weekday, from: day)
            return days.contains { $0.rawValue == weekday }
        }
    }
}
