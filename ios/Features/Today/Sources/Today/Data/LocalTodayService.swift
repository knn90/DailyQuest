import Core
import Foundation

public struct LocalTodayService: TodayService {
    private let store: SwiftDataChecklistItemStore
    private let calendar: @Sendable () -> Calendar
    private let now: @Sendable () -> Date
    private let onCompletionChanged: (@Sendable () -> Void)?
    private let toggler: ChecklistItemCompletionToggler

    /// - Parameter calendar: Read once per snapshot read, so Today follows the device's time zone as
    ///   it is now rather than as it was when the service was built.
    public init(
        store: SwiftDataChecklistItemStore,
        calendar: @escaping @Sendable () -> Calendar = { .current },
        now: @escaping @Sendable () -> Date = Date.init,
        onCompletionChanged: (@Sendable () -> Void)? = nil
    ) {
        self.store = store
        self.calendar = calendar
        self.now = now
        self.onCompletionChanged = onCompletionChanged
        self.toggler = ChecklistItemCompletionToggler(store: store, calendar: calendar, now: now)
    }

    public func todaysSnapshot() async -> TodaySnapshot {
        let calendar = calendar()
        let today = calendar.startOfDay(for: now())
        // One unfiltered read, partitioned in Swift: the due half stays identical to the old filtered
        // read (which was this read `.filter(isScheduled)`), so the widget parity holds by construction.
        guard let entries = try? await store.allChecklistItemsWithCompletedDays(asOf: today, calendar: calendar) else {
            return TodaySnapshot(dueToday: [], notScheduledToday: [])
        }
        var dueToday: [TodayChecklistItem] = []
        var notScheduledToday: [OffScheduleChecklistItem] = []
        for entry in entries {
            let checklistItem = entry.checklistItem
            let completedDays = entry.completedDays
            let streak = StreakCalculator().currentStreak(
                completedDays: completedDays,
                schedule: checklistItem.schedule,
                asOf: today,
                createdAt: checklistItem.createdAt,
                calendar: calendar
            )
            if checklistItem.schedule.isScheduled(on: today, calendar: calendar) {
                dueToday.append(TodayChecklistItem(
                    id: checklistItem.id,
                    title: checklistItem.title,
                    cueTime: checklistItem.cueTime,
                    isCompletedToday: completedDays.contains(today),
                    currentStreak: streak,
                    missedYesterday: missedYesterday(for: checklistItem, today: today, completedDays: completedDays, calendar: calendar)
                ))
            } else {
                notScheduledToday.append(OffScheduleChecklistItem(
                    id: checklistItem.id,
                    title: checklistItem.title,
                    schedule: checklistItem.schedule,
                    cueTime: checklistItem.cueTime,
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

    public func toggleCompletion(checklistItemId: UUID) async {
        guard await toggler.toggle(checklistItemId: checklistItemId) else { return }
        // Signal a persisted change so out-of-app surfaces (the widget) can refresh. The app layer
        // owns the actual WidgetKit call, keeping this module WidgetKit-free.
        onCompletionChanged?()
    }

    private func missedYesterday(
        for checklistItem: ChecklistItem,
        today: Date,
        completedDays: Set<Date>,
        calendar: Calendar
    ) -> Bool {
        let yesterday = today.addingDays(-1, in: calendar)
        guard yesterday >= calendar.startOfDay(for: checklistItem.createdAt) else { return false }
        return checklistItem.schedule.isScheduled(on: yesterday, calendar: calendar) && !completedDays.contains(yesterday)
    }
}

/// The cue-then-title ordering the due list has always used, so both lists sort through one comparator.
private protocol CueOrdered {
    var cueTime: DateComponents? { get }
    var title: String { get }
}

extension TodayChecklistItem: CueOrdered {}
extension OffScheduleChecklistItem: CueOrdered {}
