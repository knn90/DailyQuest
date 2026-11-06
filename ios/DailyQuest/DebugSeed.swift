#if DEBUG
import Core
import Foundation
import SwiftData

/// Seeds a demo task with completion history so the Today list and the streak /
/// heatmap screen show realistic data during development. Debug builds only.
///
/// Idempotent: keyed on a fixed UUID, so it inserts once and never duplicates or
/// disturbs real tasks on subsequent launches.
enum DebugSeed {
    private static let demoChecklistItemId = UUID(uuidString: "DEADBEEF-0000-0000-0000-000000000001")!

    static func seedIfNeeded(_ container: ModelContainer) {
        let context = ModelContext(container)

        let existing = try? context.fetch(
            FetchDescriptor<LocalChecklistItem>(predicate: #Predicate { $0.id == demoChecklistItemId })
        )
        guard existing?.isEmpty ?? true else { return }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let createdAt = calendar.date(byAdding: .day, value: -120, to: today) ?? today

        let checklistItem = ChecklistItem(
            id: demoChecklistItemId,
            title: "Meditate",
            details: "Ten quiet minutes before the day starts",
            schedule: .everyDay(from: CalendarDay(createdAt, calendar: calendar)),
            createdAt: createdAt
        )
        let local = LocalChecklistItem(from: checklistItem)
        context.insert(local)

        // Complete most of the last 100 days. Keep the most recent stretch unbroken
        // for a healthy current streak; drop an occasional day further back for texture.
        for offset in 0...100 {
            let skip = offset > 11 && offset % 9 == 0
            guard !skip, let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let completion = ChecklistItemCompletion(id: UUID(), checklistItemId: demoChecklistItemId, date: day)
            context.insert(LocalChecklistItemCompletion(from: completion, checklistItem: local))
        }

        try? context.save()
    }
}
#endif
