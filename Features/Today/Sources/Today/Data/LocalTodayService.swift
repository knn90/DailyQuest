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

    public func todaysSnapshot() async -> TodaySnapshot {
        let today = calendar.startOfDay(for: now())
        // One unfiltered read, partitioned in Swift: the due half stays identical to the old filtered
        // read (which was this read `.filter(isScheduled)`), so the widget parity holds by construction.
        guard let entries = try? await store.allHabitsWithCompletedDays(asOf: today, calendar: calendar) else {
            return TodaySnapshot(dueToday: [], notScheduledToday: [])
        }
        var dueToday: [TodayHabit] = []
        var notScheduledToday: [OffScheduleHabit] = []
        for entry in entries {
            let habit = entry.habit
            let completedDays = entry.completedDays
            let streak = StreakCalculator().currentStreak(
                completedDays: completedDays,
                schedule: habit.schedule,
                asOf: today,
                createdAt: habit.createdAt,
                calendar: calendar
            )
            if habit.schedule.isScheduled(on: today, calendar: calendar) {
                dueToday.append(TodayHabit(
                    id: habit.id,
                    title: habit.title,
                    cueTime: habit.cueTime,
                    isCompletedToday: completedDays.contains(today),
                    currentStreak: streak,
                    missedYesterday: missedYesterday(for: habit, today: today, completedDays: completedDays)
                ))
            } else {
                notScheduledToday.append(OffScheduleHabit(
                    id: habit.id,
                    title: habit.title,
                    schedule: habit.schedule,
                    cueTime: habit.cueTime,
                    currentStreak: streak
                ))
            }
        }
        return TodaySnapshot(
            dueToday: dueToday.sorted { Self.orderByCueThenTitle($0, $1) },
            notScheduledToday: notScheduledToday.sorted { Self.orderByCueThenTitle($0, $1) }
        )
    }

    private static func orderByCueThenTitle(_ lhs: CueOrdered, _ rhs: CueOrdered) -> Bool {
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
        guard await toggler.toggle(habitId: habitId) else { return }
        // Signal a persisted change so out-of-app surfaces (the widget) can refresh. The app layer
        // owns the actual WidgetKit call, keeping this module WidgetKit-free.
        onCompletionChanged?()
    }

    private func missedYesterday(for habit: Habit, today: Date, completedDays: Set<Date>) -> Bool {
        let yesterday = today.addingDays(-1, in: calendar)
        guard yesterday >= calendar.startOfDay(for: habit.createdAt) else { return false }
        return habit.schedule.isScheduled(on: yesterday, calendar: calendar) && !completedDays.contains(yesterday)
    }
}

/// The cue-then-title ordering the due list has always used, so both lists sort through one comparator.
private protocol CueOrdered {
    var cueTime: DateComponents? { get }
    var title: String { get }
}

extension TodayHabit: CueOrdered {}
extension OffScheduleHabit: CueOrdered {}
