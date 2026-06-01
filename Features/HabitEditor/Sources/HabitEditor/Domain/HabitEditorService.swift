import Core
import Foundation

public protocol HabitEditorService: Sendable {
    @discardableResult
    func create(_ draft: HabitDraft) async throws -> Habit
    func update(_ habit: Habit) async throws
    func archive(id: UUID) async throws
}
