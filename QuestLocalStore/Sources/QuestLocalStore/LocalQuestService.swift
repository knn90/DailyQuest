//
//  LocalQuestService.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 10/5/24.
//

import Foundation
import QuestServices

public final class LocalQuestService: QuestService {
    private let store: QuestStore

    public init(store: QuestStore) {
        self.store = store
    }

    public func getQuest(date: Date) async throws -> DailyQuest? {
        try await store.retrieve(date: date)
    }

    public func addQuest(quest: DailyQuest) async throws {
        try await store.insert(quest: quest)
    }
    
    public func addTask(title: String, to date: Date) async throws -> DailyTask {
        let task = DailyTask(id: UUID().uuidString, title: title, description: "", createdAt: date, isCompleted: false)
        try await store.addTask(task, to: date)

        return task
    }
    
    public func updateTask(_ task: DailyTask, for date: Date) async throws {
        try await store.updateTask(task, for: date)
    }
    
    public func deleteTask(_ task: DailyTask, from date: Date) async throws {
        try await store.deleteTask(task, from: date)
    }
}
