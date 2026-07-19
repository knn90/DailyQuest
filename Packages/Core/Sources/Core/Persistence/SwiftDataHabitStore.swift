import Foundation
import SwiftData

@ModelActor
public actor SwiftDataHabitStore {
    public enum StoreError: Error, Equatable {
        case habitNotFound
    }

    public func insert(_ habit: Habit) throws {
        modelContext.insert(LocalHabit(from: habit))
        try modelContext.save()
    }

    public func update(_ habit: Habit) throws {
        let local = try requireLocalHabit(id: habit.id)
        local.title = habit.title
        local.identityTag = habit.identityTag
        local.tinyVersion = habit.tinyVersion
        switch habit.schedule {
        case .daily:
            local.scheduleKindRaw = "daily"
            local.scheduleWeekdays = []
        case .weekdays(let days):
            local.scheduleKindRaw = "weekdays"
            local.scheduleWeekdays = days.map(\.rawValue).sorted()
        }
        local.cueHour = habit.cueTime?.hour
        local.cueMinute = habit.cueTime?.minute
        local.createdAt = habit.createdAt
        local.archivedAt = habit.archivedAt
        try modelContext.save()
    }

    public func archive(id: UUID, at date: Date = Date()) throws {
        let local = try requireLocalHabit(id: id)
        local.archivedAt = date
        try modelContext.save()
    }

    /// Permanently removes the habit. Its completions are erased via the `.cascade` delete rule
    /// on `LocalHabit.completions`.
    public func delete(id: UUID) throws {
        let local = try requireLocalHabit(id: id)
        modelContext.delete(local)
        try modelContext.save()
    }

    public func fetchHabit(id: UUID) throws -> Habit? {
        let descriptor = FetchDescriptor<LocalHabit>(predicate: #Predicate { $0.id == id })
        return try modelContext.fetch(descriptor).first?.toDomain()
    }

    /// All non-archived habits, irrespective of weekday — used to (re)schedule reminders for every
    /// active habit, including those not due today.
    public func fetchActiveHabits() throws -> [Habit] {
        let descriptor = FetchDescriptor<LocalHabit>(
            predicate: #Predicate { $0.archivedAt == nil },
            sortBy: [SortDescriptor(\.createdAt), SortDescriptor(\.title)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    public func fetchHabits(activeOn date: Date, calendar: Calendar = .current) throws -> [Habit] {
        let weekday = calendar.component(.weekday, from: date)
        // SwiftData predicates over `[Int].contains` on stored arrays are flaky,
        // so we fetch unarchived habits and apply the schedule filter in Swift.
        let descriptor = FetchDescriptor<LocalHabit>(
            predicate: #Predicate { $0.archivedAt == nil },
            sortBy: [SortDescriptor(\.createdAt), SortDescriptor(\.title)]
        )
        return try modelContext.fetch(descriptor)
            .filter { local in
                switch local.scheduleKindRaw {
                case "daily": return true
                case "weekdays": return local.scheduleWeekdays.contains(weekday)
                default: return false
                }
            }
            .map { $0.toDomain() }
    }

    public func insertCompletion(_ completion: HabitCompletion) throws {
        let local = try requireLocalHabit(id: completion.habitId)
        modelContext.insert(LocalHabitCompletion(from: completion, habit: local))
        try modelContext.save()
    }

    public func deleteCompletion(habitId: UUID, date: Date) throws {
        let local = try requireLocalHabit(id: habitId)
        for completion in local.completions where completion.date == date {
            modelContext.delete(completion)
        }
        try modelContext.save()
    }

    /// Records a completion at `day` when nothing falls in `[day, through)`, otherwise clears every
    /// completion in that window.
    ///
    /// Deliberately one actor-isolated step with no interior `await`: as separate fetch-then-write
    /// calls, two toggles racing for the same habit could both observe "not completed" and both
    /// insert. Two taps on the widget — where nothing flips until WidgetKit reloads — make that
    /// window easy to hit.
    /// - Returns: `true` if the habit is now completed for `day`, `false` if it was cleared.
    @discardableResult
    public func toggleCompletion(habitId: UUID, day: Date, through: Date) throws -> Bool {
        let local = try PerfLog.measure("      requireLocalHabit") { try requireLocalHabit(id: habitId) }
        let existing = PerfLog.measure("      filter completions") {
            local.completions.filter { $0.date >= day && $0.date < through }
        }
        PerfLog.measure("      insert/delete") {
            if existing.isEmpty {
                modelContext.insert(
                    LocalHabitCompletion(
                        from: HabitCompletion(id: UUID(), habitId: habitId, date: day),
                        habit: local
                    )
                )
            } else {
                existing.forEach(modelContext.delete)
            }
        }
        try PerfLog.measure("      modelContext.save") { try modelContext.save() }
        return existing.isEmpty
    }

    /// Days (normalized to `startOfDay`) on which `habit` was completed, from its creation through
    /// `day` inclusive. Shared by the Today list and the widget so their completion sets — and hence
    /// the streaks derived from them — can't silently drift apart.
    public func completedDays(for habit: Habit, upTo day: Date, calendar: Calendar = .current) throws -> Set<Date> {
        let from = calendar.startOfDay(for: habit.createdAt)
        let to = day.addingDays(1, in: calendar)
        let completions = try fetchCompletions(habitId: habit.id, from: from, to: to)
        return Set(completions.map { calendar.startOfDay(for: $0.date) })
    }

    public func fetchCompletions(habitId: UUID, from: Date, to: Date) throws -> [HabitCompletion] {
        let local = try requireLocalHabit(id: habitId)
        return local.completions
            .filter { $0.date >= from && $0.date < to }
            .sorted { $0.date < $1.date }
            .map { HabitCompletion(id: $0.id, habitId: habitId, date: $0.date) }
    }

    private func requireLocalHabit(id: UUID) throws -> LocalHabit {
        let descriptor = FetchDescriptor<LocalHabit>(predicate: #Predicate { $0.id == id })
        guard let local = try modelContext.fetch(descriptor).first else {
            throw StoreError.habitNotFound
        }
        return local
    }
}
