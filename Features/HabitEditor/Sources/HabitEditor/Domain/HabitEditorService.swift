import Core
import Foundation

public protocol HabitEditorService: Sendable {
    func fetch(id: UUID) async throws -> Habit?
    @discardableResult
    func create(_ draft: HabitDraft) async throws -> Habit
    func update(_ habit: Habit) async throws
    func archive(id: UUID) async throws
    func delete(id: UUID) async throws
}
