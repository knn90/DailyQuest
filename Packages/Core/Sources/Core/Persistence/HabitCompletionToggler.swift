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
    ///
    /// Owns only the day policy — which instant "today" starts at, and that a completion is stored
    /// at start-of-day rather than at the current time. The write itself is one atomic step inside
    /// the store so concurrent toggles can't both insert.
    /// - Returns: `false` if nothing was written (unknown habit, or the write failed); `true` otherwise.
    @discardableResult
    public func toggle(habitId: UUID) async -> Bool {
        let today = calendar.startOfDay(for: now())
        let tomorrow = today.addingDays(1, in: calendar)
        do {
            try await store.toggleCompletion(habitId: habitId, day: today, through: tomorrow)
            return true
        } catch {
            return false
        }
    }
}
