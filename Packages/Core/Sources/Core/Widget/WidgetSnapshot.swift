import Foundation

/// A single habit as the widget renders it — no schedule/streak detail, just what a glanceable
/// surface needs: a title and whether it's done today.
public struct WidgetHabit: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let isCompletedToday: Bool

    public init(id: UUID, title: String, isCompletedToday: Bool) {
        self.id = id
        self.title = title
        self.isCompletedToday = isCompletedToday
    }
}

/// Immutable value the widget renders from — today's habits plus a single app-level streak number.
/// Assembled by `WidgetSnapshotReader`; carries no SwiftData so it crosses into the widget process
/// (and previews/tests) cleanly.
public struct WidgetSnapshot: Equatable, Sendable {
    /// Max current streak across today's scheduled habits (0 when none are scheduled).
    public let currentStreak: Int
    /// Today's scheduled habits, already in the app's Today display order.
    public let habits: [WidgetHabit]

    public init(currentStreak: Int, habits: [WidgetHabit]) {
        self.currentStreak = currentStreak
        self.habits = habits
    }

    /// Nothing to show — no habits scheduled today, or the store couldn't be read.
    public static let empty = WidgetSnapshot(currentStreak: 0, habits: [])

    /// No habits scheduled today — widgets show an empty state rather than a "0" streak.
    public var isEmpty: Bool { habits.isEmpty }

    /// Habits still to do today.
    public var remainingCount: Int { habits.filter { !$0.isCompletedToday }.count }

    /// First incomplete habit in display order — the "next up" the compact families surface.
    public var nextHabit: WidgetHabit? { habits.first { !$0.isCompletedToday } }

    /// Share of today's habits completed, in `0...1` — drives the accessory ring. 0 when empty.
    public var completedFraction: Double {
        guard !habits.isEmpty else { return 0 }
        return Double(habits.count - remainingCount) / Double(habits.count)
    }
}
