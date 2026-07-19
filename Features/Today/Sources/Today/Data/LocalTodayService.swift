import Core
import Foundation

public struct LocalTodayService: TodayService {
    private let store: SwiftDataHabitStore
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let onCompletionChanged: (@Sendable () -> Void)?
    private let toggler: HabitCompletionToggler

    public init(
        store: SwiftDataHabitStore,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = Date.init,
        onCompletionChanged: (@Sendable () -> Void)? = nil
    ) {
        self.store = store
        self.calendar = calendar
        self.now = now
        self.onCompletionChanged = onCompletionChanged
        self.toggler = HabitCompletionToggler(store: store, calendar: calendar, now: now)
    }

    public func todaysHabits() async -> [TodayHabit] {
        let today = calendar.startOfDay(for: now())
        let fetched = await PerfLog.measureAsync("  store.fetchHabits") {
            try? await store.fetchHabits(activeOn: today, calendar: calendar)
        }
        guard let habits = fetched else { return [] }
        PerfLog.mark("  fetched \(habits.count) habits — starting per-habit loop")
        var result: [TodayHabit] = []
        for habit in habits {
            let completedDays: Set<Date> = await PerfLog.measureAsync("    completedDays(\(habit.title))") {
                await self.completedDays(for: habit, upTo: today)
            }
            result.append(
                TodayHabit(
                    id: habit.id,
                    title: habit.title,
                    cueTime: habit.cueTime,
                    isCompletedToday: completedDays.contains(today),
                    currentStreak: StreakCalculator().currentStreak(
                        completedDays: completedDays,
                        schedule: habit.schedule,
                        asOf: today,
                        createdAt: habit.createdAt,
                        calendar: calendar
                    ),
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
        let didToggle = await PerfLog.measureAsync("  store.toggler.toggle") {
            await toggler.toggle(habitId: habitId)
        }
        guard didToggle else { return }
        // Signal a persisted change so out-of-app surfaces (the widget) can refresh. The app layer
        // owns the actual WidgetKit call, keeping this module WidgetKit-free.
        PerfLog.measure("  onCompletionChanged (widget reload)") { onCompletionChanged?() }
    }

    private func completedDays(for habit: Habit, upTo today: Date) async -> Set<Date> {
        (try? await store.completedDays(for: habit, upTo: today, calendar: calendar)) ?? []
    }

    private func missedYesterday(for habit: Habit, today: Date, completedDays: Set<Date>) -> Bool {
        let yesterday = today.addingDays(-1, in: calendar)
        guard yesterday >= calendar.startOfDay(for: habit.createdAt) else { return false }
        return habit.schedule.isScheduled(on: yesterday, calendar: calendar) && !completedDays.contains(yesterday)
    }
}
