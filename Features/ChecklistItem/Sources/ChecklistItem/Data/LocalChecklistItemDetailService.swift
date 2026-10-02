import Core
import Foundation

/// Thin reader over `SwiftDataChecklistItemStore`. Computation (streaks, heatmap) lives in the ViewModel;
/// this only fetches the task and its completions, normalised to one per calendar day.
public struct LocalChecklistItemDetailService: ChecklistItemDetailService {
    private let store: SwiftDataChecklistItemStore
    private let calendar: Calendar

    public init(store: SwiftDataChecklistItemStore, calendar: Calendar = .current) {
        self.store = store
        self.calendar = calendar
    }

    public func checklistItem(id: UUID) async -> ChecklistItem? {
        try? await store.fetchChecklistItem(id: id)
    }

    public func completions(forChecklistItemId id: UUID, from: Date, to: Date) async -> [ChecklistItemCompletion] {
        guard let raw = try? await store.fetchCompletions(checklistItemId: id, from: from, to: to) else {
            return []
        }
        // `store.fetchCompletions` already returns ascending, so the first completion seen for a
        // day is the earliest — keep it and drop later same-day duplicates.
        var seenDays = Set<Date>()
        var result: [ChecklistItemCompletion] = []
        for completion in raw {
            let day = calendar.startOfDay(for: completion.date)
            if seenDays.insert(day).inserted {
                result.append(completion)
            }
        }
        return result
    }
}
