import Foundation

/// Reads the shared store into a `WidgetSnapshot`. Mirrors `LocalTodayService.todaysChecklistItems()`'s
/// fetch shape (same `fetchChecklistItems(activeOn:)` filter, same completion bucketing, same
/// `StreakCalculator`) so the widget and the in-app Today list stay in agreement, but produces the
/// compact widget value instead of the richer `TodayChecklistItem`. Kept in Core so the whole read path is
/// unit-testable against an in-memory container without pulling in the Today feature module.
public struct WidgetSnapshotReader: Sendable {
    private let store: SwiftDataChecklistItemStore
    private let calendar: Calendar
    private let streakCalculator = StreakCalculator()

    public init(store: SwiftDataChecklistItemStore, calendar: Calendar = .current) {
        self.store = store
        self.calendar = calendar
    }

    /// Today's scheduled tasks (with completion) plus the max per-task current streak, as of `now`.
    /// Degrades to an empty snapshot on any store error so the widget never crashes its process.
    public func snapshot(asOf now: Date) async -> WidgetSnapshot {
        let today = calendar.startOfDay(for: now)
        guard let entries = try? await store.checklistItemsWithCompletedDays(activeOn: today, calendar: calendar) else {
            return .empty
        }

        var widgetChecklistItems: [WidgetChecklistItem] = []
        var maxStreak = 0
        for entry in entries.sorted(by: { Self.displayOrder($0.checklistItem, $1.checklistItem) }) {
            let checklistItem = entry.checklistItem
            let completedDays = entry.completedDays
            let streak = streakCalculator.currentStreak(
                completedDays: completedDays,
                schedule: checklistItem.schedule,
                asOf: today,
                createdAt: checklistItem.createdAt,
                calendar: calendar
            )
            maxStreak = max(maxStreak, streak)
            widgetChecklistItems.append(
                WidgetChecklistItem(id: checklistItem.id, title: checklistItem.title, isCompletedToday: completedDays.contains(today))
            )
        }
        return WidgetSnapshot(currentStreak: maxStreak, checklistItems: widgetChecklistItems)
    }

    /// Same ordering as Today: earliest cue time first, untimed last, then title.
    private static func displayOrder(_ lhs: ChecklistItem, _ rhs: ChecklistItem) -> Bool {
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
