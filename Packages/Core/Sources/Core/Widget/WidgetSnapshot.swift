import Foundation

/// A single task as the widget renders it — no schedule/streak detail, just what a glanceable
/// surface needs: a title and whether it's done today.
public struct WidgetChecklistItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let isCompletedToday: Bool

    public init(id: UUID, title: String, isCompletedToday: Bool) {
        self.id = id
        self.title = title
        self.isCompletedToday = isCompletedToday
    }
}

/// Immutable value the widget renders from — today's tasks plus a single app-level streak number.
/// Assembled by `WidgetSnapshotReader`; carries no SwiftData so it crosses into the widget process
/// (and previews/tests) cleanly.
public struct WidgetSnapshot: Equatable, Sendable {
    /// Max current streak across today's scheduled tasks (0 when none are scheduled).
    public let currentStreak: Int
    /// Today's scheduled tasks, already in the app's Today display order.
    public let checklistItems: [WidgetChecklistItem]

    public init(currentStreak: Int, checklistItems: [WidgetChecklistItem]) {
        self.currentStreak = currentStreak
        self.checklistItems = checklistItems
    }

    /// Nothing to show — no tasks scheduled today, or the store couldn't be read.
    public static let empty = WidgetSnapshot(currentStreak: 0, checklistItems: [])

    /// No tasks scheduled today — widgets show an empty state rather than a "0" streak.
    public var isEmpty: Bool { checklistItems.isEmpty }

    /// Tasks still to do today.
    public var remainingCount: Int { checklistItems.filter { !$0.isCompletedToday }.count }

    /// First incomplete task in display order — the "next up" the compact families surface.
    public var nextChecklistItem: WidgetChecklistItem? { checklistItems.first { !$0.isCompletedToday } }

    /// Share of today's tasks completed, in `0...1` — drives the accessory ring. 0 when empty.
    public var completedFraction: Double {
        guard !checklistItems.isEmpty else { return 0 }
        return Double(checklistItems.count - remainingCount) / Double(checklistItems.count)
    }
}
