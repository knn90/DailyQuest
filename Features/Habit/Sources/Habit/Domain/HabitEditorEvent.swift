import Core
import Foundation

/// A change made through the editor that downstream features (e.g. Reminders) react to.
/// Wiring of the listener is handled in #38.
public enum HabitEditorEvent: Equatable, Sendable {
    case created(Habit)
    case updated(Habit)
    case archived(UUID)
    case deleted(UUID)
}
