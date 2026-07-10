#if DEBUG
import Core
import Foundation
import SwiftData

/// Seeds a demo habit with completion history so the Today list and the streak /
/// heatmap screen show realistic data during development. Debug builds only.
///
/// Idempotent: keyed on a fixed UUID, so it inserts once and never duplicates or
/// disturbs real habits on subsequent launches.
enum DebugSeed {
    private static let demoHabitId = UUID(uuidString: "DEADBEEF-0000-0000-0000-000000000001")!

    static func seedIfNeeded(_ container: ModelContainer) {
        let context = ModelContext(container)

        let existing = try? context.fetch(
            FetchDescriptor<LocalHabit>(predicate: #Predicate { $0.id == demoHabitId })
        )
        guard existing?.isEmpty ?? true else { return }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let createdAt = calendar.date(byAdding: .day, value: -120, to: today) ?? today

        let habit = Habit(
            id: demoHabitId,
            title: "Meditate",
            identityTag: "shows up for themselves every day",
            tinyVersion: "Take one deep breath",
            schedule: .daily,
            createdAt: createdAt
        )
        let local = LocalHabit(from: habit)
        context.insert(local)

        // Complete most of the last 100 days. Keep the most recent stretch unbroken
        // for a healthy current streak; drop an occasional day further back for texture.
        for offset in 0...100 {
            let skip = offset > 11 && offset % 9 == 0
            guard !skip, let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let completion = HabitCompletion(id: UUID(), habitId: demoHabitId, date: day)
            context.insert(LocalHabitCompletion(from: completion, habit: local))
        }

        try? context.save()
    }
}
#endif
