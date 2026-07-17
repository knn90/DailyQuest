import Foundation

/// Toggles a habit's completion for the current day.
///
/// The single implementation of that rule, shared by the Today feature and the widget's
/// completion App Intent. The intent can't import a feature module, so this lives in Core —
/// and stays free of WidgetKit/AppIntents so both sides can own their own refresh signalling.
public struct HabitCompletionToggler: Sendable {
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

    /// Completes the habit if it isn't completed today, otherwise clears today's completion.
    /// - Returns: `false` when the habit doesn't exist (nothing was written); `true` otherwise.
    @discardableResult
    public func toggle(habitId: UUID) async -> Bool {
        let today = calendar.startOfDay(for: now())
        let tomorrow = today.addingDays(1, in: calendar)
        guard let existing = try? await store.fetchCompletions(habitId: habitId, from: today, to: tomorrow) else {
            return false
        }
        if existing.isEmpty {
            try? await store.insertCompletion(HabitCompletion(id: UUID(), habitId: habitId, date: today))
        } else {
            for completion in existing {
                // Delete by the stored instant, not by `today`: `deleteCompletion` matches on exact
                // date equality, so a completion logged mid-day would survive a delete keyed to
                // start-of-day.
                try? await store.deleteCompletion(habitId: habitId, date: completion.date)
            }
        }
        return true
    }
}
