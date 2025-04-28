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
        case getAllQuests(Date, Date)
    }
    
    private let getQuestResult: Result<DailyQuest?, Error>
    private let createQuestResult: Result<Void, Error>
    private let addTaskResult: Result<DailyTask, Error>
    private let toggleTaskResult: Result<Void, Error>
    private let deleteTaskResult: Result<Void, Error>
    private let getAllQuestsResult: Result<[DailyQuest]?, Error>
    
    private(set) var messages = [Message]()
    
    init(
        getQuestResult: Result<DailyQuest?, Error> = .success(nil),
        createQuestResult: Result<Void, Error> = .success(()),
        addTaskResult: Result<DailyTask, Error> = .success(uniqueTask()),
        toggleTaskResult: Result<Void, Error> = .success(()),
        deleteTaskResult: Result<Void, Error> = .success(()),
        getAllQuestsResult: Result<[DailyQuest]?, Error> = .success(nil)
    ) {
        self.getQuestResult = getQuestResult
        self.createQuestResult = createQuestResult
        self.addTaskResult = addTaskResult
        self.toggleTaskResult = toggleTaskResult
        self.deleteTaskResult = deleteTaskResult
        self.getAllQuestsResult = getAllQuestsResult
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
    
    func getAllQuests(from startDate: Date, to endDate: Date) async throws -> [DailyQuest]? {
        messages.append(.getAllQuests(startDate, endDate))
        return try getAllQuestsResult.get()
    }
}
