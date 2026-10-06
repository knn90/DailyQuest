import Core
import Foundation

/// A change made through the editor that downstream features (e.g. Reminders) react to.
/// Wiring of the listener is handled in #38.
public enum ChecklistItemEditorEvent: Equatable, Sendable {
    case created(ChecklistItem)
    case updated(ChecklistItem)
    case archived(UUID)
    case deleted(UUID)
}
