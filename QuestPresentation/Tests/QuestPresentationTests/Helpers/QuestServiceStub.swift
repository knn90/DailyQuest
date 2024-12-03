//
//  QuestServiceStub.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import Foundation
import QuestServices

final class QuestServiceStub: QuestService {
    enum Message: Equatable {
        case getLatestQuest
        case getQuest(Date)
        case addQuest(DailyQuest)
        case addTask(String)
        case update(DailyTask)
        case delete(DailyTask)
    }
    
    private let getQuestResult: Result<DailyQuest?, Error>
    private let createQuestResult: Result<Void, Error>
    private let addTaskResult: Result<DailyTask, Error>
    private let toggleTaskResult: Result<Void, Error>
    private let deleteTaskResult: Result<Void, Error>
    private(set) var messages = [Message]()
    
    init(
        getQuestResult: Result<DailyQuest?, Error>,
        createQuestResult: Result<Void, Error>,
        addTaskResult: Result<DailyTask, Error>,
        toggleTaskResult: Result<Void, Error>,
        deleteTaskResult: Result<Void, Error>
    ) {
        self.getQuestResult = getQuestResult
        self.createQuestResult = createQuestResult
        self.addTaskResult = addTaskResult
        self.toggleTaskResult = toggleTaskResult
        self.deleteTaskResult = deleteTaskResult
    }
    
    func getLatestQuest() async throws -> DailyQuest? {
        messages.append(.getLatestQuest)
        return try getQuestResult.get()
    }
    
    func getQuest(by date: Date) async throws -> DailyQuest? {
        messages.append(.getQuest(date))
        return try getQuestResult.get()
    }
    
    func addQuest(quest: DailyQuest) async throws {
        messages.append(.addQuest(quest))
        return try createQuestResult.get()
    }
    
    func addTask(title: String) async throws -> DailyTask {
        messages.append(.addTask(title))
        return try addTaskResult.get()
    }
    
    func updateTask(_ task: DailyTask) async throws {
        messages.append(.update(task))
        return try toggleTaskResult.get()
    }
    
    func deleteTask(_ task: DailyTask) async throws {
        messages.append(.delete(task))
        return try deleteTaskResult.get()
    }
}
