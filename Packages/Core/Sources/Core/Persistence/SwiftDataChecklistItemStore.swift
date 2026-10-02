import Foundation
import SwiftData

@ModelActor
public actor SwiftDataChecklistItemStore {
    public enum StoreError: Error, Equatable {
        case checklistItemNotFound
    }

    public func insert(_ checklistItem: ChecklistItem) throws {
        modelContext.insert(LocalChecklistItem(from: checklistItem))
        try modelContext.save()
    }

    public func update(_ checklistItem: ChecklistItem) throws {
        let local = try requireLocalChecklistItem(id: checklistItem.id)
        local.title = checklistItem.title
        local.details = checklistItem.details
        switch checklistItem.schedule {
        case .daily:
            local.scheduleKindRaw = "daily"
            local.scheduleWeekdays = []
        case .weekdays(let days):
            local.scheduleKindRaw = "weekdays"
            local.scheduleWeekdays = days.map(\.rawValue).sorted()
        }
        local.cueHour = checklistItem.cueTime?.hour
        local.cueMinute = checklistItem.cueTime?.minute
        local.createdAt = checklistItem.createdAt
        local.archivedAt = checklistItem.archivedAt
        try modelContext.save()
    }

    public func archive(id: UUID, at date: Date = Date()) throws {
        let local = try requireLocalChecklistItem(id: id)
        local.archivedAt = date
        try modelContext.save()
    }

    /// Permanently removes the task. Its completions are erased via the `.cascade` delete rule
    /// on `LocalChecklistItem.completions`.
    public func delete(id: UUID) throws {
        let local = try requireLocalChecklistItem(id: id)
        modelContext.delete(local)
        try modelContext.save()
    }

    public func fetchChecklistItem(id: UUID) throws -> ChecklistItem? {
        let descriptor = FetchDescriptor<LocalChecklistItem>(predicate: #Predicate { $0.id == id })
        return try modelContext.fetch(descriptor).first?.toDomain()
    }

    /// All non-archived tasks, irrespective of weekday — used to (re)schedule reminders for every
    /// active task, including those not due today.
    public func fetchActiveChecklistItems() throws -> [ChecklistItem] {
        try activeLocalChecklistItems().map { $0.toDomain() }
    }

    public func fetchChecklistItems(activeOn date: Date, calendar: Calendar = .current) throws -> [ChecklistItem] {
        try localChecklistItems(activeOn: date, calendar: calendar).map { $0.toDomain() }
    }

    /// Every non-archived task paired with its completed days, from its creation through `date`
    /// inclusive, with no weekday filter. `checklistItemsWithCompletedDays(activeOn:)` is this read narrowed
    /// to what's due, so the completion-window logic below has no second copy.
    ///
    /// Reads each task's already-loaded `completions` relationship instead of re-fetching it by id
    /// — the per-task round trip was the Today list's N+1.
    public func allChecklistItemsWithCompletedDays(
        asOf date: Date,
        calendar: Calendar = .current
    ) throws -> [ChecklistItemWithCompletedDays] {
        let to = date.addingDays(1, in: calendar)
        return try activeLocalChecklistItems().map { local in
            let from = calendar.startOfDay(for: local.createdAt)
            let days = local.completions
                .filter { $0.date >= from && $0.date < to }
                .map { calendar.startOfDay(for: $0.date) }
            return ChecklistItemWithCompletedDays(checklistItem: local.toDomain(), completedDays: Set(days))
        }
    }

    /// Today's tasks paired with their completed days, resolved in a single actor call.
    ///
    /// The as-of read narrowed to what's due on `date`, so the completion-window logic exists once.
    /// Both the Today list and the widget snapshot read through here so their completion sets can't
    /// drift.
    public func checklistItemsWithCompletedDays(
        activeOn date: Date,
        calendar: Calendar = .current
    ) throws -> [ChecklistItemWithCompletedDays] {
        try allChecklistItemsWithCompletedDays(asOf: date, calendar: calendar)
            .filter { $0.checklistItem.schedule.isScheduled(on: date, calendar: calendar) }
    }

    private func activeLocalChecklistItems() throws -> [LocalChecklistItem] {
        let descriptor = FetchDescriptor<LocalChecklistItem>(
            predicate: #Predicate { $0.archivedAt == nil },
            sortBy: [SortDescriptor(\.createdAt), SortDescriptor(\.title)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func localChecklistItems(activeOn date: Date, calendar: Calendar) throws -> [LocalChecklistItem] {
        let weekday = calendar.component(.weekday, from: date)
        // SwiftData predicates over `[Int].contains` on stored arrays are flaky,
        // so we fetch unarchived tasks and apply the schedule filter in Swift.
        return try activeLocalChecklistItems()
            .filter { local in
                switch local.scheduleKindRaw {
                case "daily": return true
                case "weekdays": return local.scheduleWeekdays.contains(weekday)
                default: return false
                }
            }
    }

    public func insertCompletion(_ completion: ChecklistItemCompletion) throws {
        let local = try requireLocalChecklistItem(id: completion.checklistItemId)
        modelContext.insert(LocalChecklistItemCompletion(from: completion, checklistItem: local))
        try modelContext.save()
    }

    public func deleteCompletion(checklistItemId: UUID, date: Date) throws {
        let local = try requireLocalChecklistItem(id: checklistItemId)
        for completion in local.completions where completion.date == date {
            modelContext.delete(completion)
        }
        try modelContext.save()
    }

    /// Records a completion at `day` when nothing falls in `[day, through)`, otherwise clears every
    /// completion in that window.
    ///
    /// Deliberately one actor-isolated step with no interior `await`: as separate fetch-then-write
    /// calls, two toggles racing for the same task could both observe "not completed" and both
    /// insert. Two taps on the widget — where nothing flips until WidgetKit reloads — make that
    /// window easy to hit.
    /// - Returns: `true` if the task is now completed for `day`, `false` if it was cleared.
    @discardableResult
    public func toggleCompletion(checklistItemId: UUID, day: Date, through: Date) throws -> Bool {
        let local = try requireLocalChecklistItem(id: checklistItemId)
        let existing = local.completions.filter { $0.date >= day && $0.date < through }
        if existing.isEmpty {
            modelContext.insert(
                LocalChecklistItemCompletion(
                    from: ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItemId, date: day),
                    checklistItem: local
                )
            )
        } else {
            existing.forEach(modelContext.delete)
        }
        try modelContext.save()
        return existing.isEmpty
    }

    /// Days (normalized to `startOfDay`) on which `checklistItem` was completed, from its creation through
    /// `day` inclusive. Shared by the Today list and the widget so their completion sets — and hence
    /// the streaks derived from them — can't silently drift apart.
    public func completedDays(for checklistItem: ChecklistItem, upTo day: Date, calendar: Calendar = .current) throws -> Set<Date> {
        let from = calendar.startOfDay(for: checklistItem.createdAt)
        let to = day.addingDays(1, in: calendar)
        let completions = try fetchCompletions(checklistItemId: checklistItem.id, from: from, to: to)
        return Set(completions.map { calendar.startOfDay(for: $0.date) })
    }

    public func fetchCompletions(checklistItemId: UUID, from: Date, to: Date) throws -> [ChecklistItemCompletion] {
        let local = try requireLocalChecklistItem(id: checklistItemId)
        return local.completions
            .filter { $0.date >= from && $0.date < to }
            .sorted { $0.date < $1.date }
            .map { ChecklistItemCompletion(id: $0.id, checklistItemId: checklistItemId, date: $0.date) }
    }

    private func requireLocalChecklistItem(id: UUID) throws -> LocalChecklistItem {
        let descriptor = FetchDescriptor<LocalChecklistItem>(predicate: #Predicate { $0.id == id })
        guard let local = try modelContext.fetch(descriptor).first else {
            throw StoreError.checklistItemNotFound
        }
        return local
    }
}
