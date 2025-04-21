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
    
    public func getLatestQuest() async throws -> DailyQuest? {
        return try await store.getLatestQuest()
    }
    
    public func getQuest(by date: Date) async throws -> DailyQuest? {
        return try await store.getQuest(by: date)
    }
    
    public func addQuest(quest: DailyQuest) async throws {
        try await store.insert(quest: quest)
    }
    
    public func addTask(title: String) async throws -> DailyTask {
        let task = DailyTask(id: UUID().uuidString, title: title, description: "", isCompleted: false, timestamp: Date())
        try await store.addTask(task)
        
        return task
    }
    
    public func updateTask(_ task: DailyTask) async throws {
        try await store.updateTask(task)
    }
    
    public func deleteTask(_ task: DailyTask) async throws {
        try await store.deleteTask(task)
    }
    
    public func getAllQuests(from startDate: Date, to endDate: Date) async throws -> [DailyQuest]? {
        return try await store.getAllQuests(from: startDate, to: endDate)
    }
}
