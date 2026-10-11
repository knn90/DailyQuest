import Foundation

/// Toggles a task's completion for the current day.
///
/// The single implementation of that rule, shared by the Today feature and the widget's
/// completion App Intent. The intent can't import a feature module, so this lives in Core —
/// and stays free of WidgetKit/AppIntents so both sides can own their own refresh signalling.
public struct ChecklistItemCompletionToggler: Sendable {
    private let store: SwiftDataChecklistItemStore
    private let calendar: @Sendable () -> Calendar
    private let now: @Sendable () -> Date

    /// - Parameter calendar: Read once per toggle, so a toggle follows the device's time zone as it
    ///   is now rather than as it was when the toggler was built.
    public init(
        store: SwiftDataChecklistItemStore,
        calendar: @escaping @Sendable () -> Calendar = { .current },
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.store = store
        self.calendar = calendar
        self.now = now
    }

    /// Completes the task if it isn't completed today, otherwise clears today's completion.
    ///
    /// Owns only the day policy — which instant "today" starts at, and that a completion is stored
    /// at start-of-day rather than at the current time. The write itself is one atomic step inside
    /// the store so concurrent toggles can't both insert.
    /// - Returns: `false` if nothing was written (unknown task, or the write failed); `true` otherwise.
    @discardableResult
    public func toggle(checklistItemId: UUID) async -> Bool {
        let calendar = calendar()
        let today = calendar.startOfDay(for: now())
        let tomorrow = today.addingDays(1, in: calendar)
        do {
            try await store.toggleCompletion(checklistItemId: checklistItemId, day: today, through: tomorrow)
            return true
        } catch {
            return false
        }
    }
}
