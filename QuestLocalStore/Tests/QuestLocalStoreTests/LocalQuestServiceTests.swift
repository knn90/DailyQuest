//
//  LocalQuestServiceTests.swift
//  DailyQuestTests
//
//  Created by Khoi Nguyen on 10/5/24.
//

import Foundation
import XCTest
import QuestServices

@testable import QuestLocalStore

final class LocalQuestServiceTests: XCTestCase {
    func test_getLatestQuest_throwsErrorOnRetrieveFailed() async throws {
        let stubError = NSError(domain: "Get quest error", code: 2)
        let (sut, _) = makeSUT(stubResult: .failure(stubError))
        
        await XCTAssertThrowsErrorAsync(try await sut.getLatestQuest(), stubError)
    }
    
    func test_getLatestQuest_sendsGetLatestQuestMessageToQuestStore() async throws {
        let stubTasks = [uniqueTask(), uniqueTask(), completedTask()]
        
        let timestamp = Date(timeIntervalSince1970: 92893423)
        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: stubTasks)
        let (sut, store) = makeSUT(stubResult: .success(stubQuest))
        
        _ = try await sut.getLatestQuest()
        
        XCTAssertEqual(store.message, [.getLatestQuest])
    }
    
    func test_getLatestQuest_deliverNilOnStoreRetrieveNil() async throws {
        let (sut, _) = makeSUT(stubResult: .success(nil))
        
        let receivedQuest = try await sut.getLatestQuest()
        
        XCTAssertNil(receivedQuest)
    }
    
    func test_getLatestQuest_deliverFoundQuestOnRetrieveSuccess() async throws {
        let stubTasks = [uniqueTask(), uniqueTask(), completedTask()]
        
        let timestamp = Date(timeIntervalSince1970: 92893423)
        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: stubTasks)
        let (sut, _) = makeSUT(stubResult: .success(stubQuest))
        
        let receivedQuest = try await sut.getLatestQuest()
        
        XCTAssertEqual(receivedQuest, stubQuest)
    }
    
    func test_addQuest_insertsNewQuestToStore() async throws {
        let (sut, store) = makeSUT()
        let quest = uniqueQuest()
        
        try await sut.addQuest(quest: quest)
        
        XCTAssertEqual(store.message, [.insert(quest)])
    }
    
    func test_addQuest_throwsErrorWhenStoreAddingQuestFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))
        
        await XCTAssertThrowsErrorAsync(try await sut.addQuest(quest: uniqueQuest()), stubError)
    }
    
    func test_addTask_sendsAddTaskMessageToQuestStore() async throws {
        let title = "any title"
        let (sut, questStore) = makeSUT()
        
        _ = try await sut.addTask(title: title)
        
        XCTAssertEqual(questStore.message, [.addTask(title)])
    }
    
    func test_addTaskTwice_sendsAddTaskMessageToQuestStoreTwice() async throws {
        let title = "any title"
        let (sut, questStore) = makeSUT()
        
        _ = try await sut.addTask(title: title)
        _ = try await sut.addTask(title: title)
        
        XCTAssertEqual(questStore.message, [.addTask(title), .addTask(title)])
    }
    
    
    func test_addTasks_throwsErrorWhenStoreAddingTaskFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))
        
        await XCTAssertThrowsErrorAsync(try await sut.addTask(title: "any title"), stubError)
    }
    
    func test_updateTask_sendsAddTaskMessageToQuestStore() async throws {
        let task = uniqueTask()
        let date = fixedDate()
        let (sut, questStore) = makeSUT()
        
        _ = try await sut.updateTask(task)
        
        XCTAssertEqual(questStore.message, [.updateTask(task)])
    }
    
    func test_updateTaskTwice_sendsAddTaskMessageToQuestStoreTwice() async throws {
        let task = uniqueTask()
        let (sut, questStore) = makeSUT()
        
        _ = try await sut.updateTask(task)
        _ = try await sut.updateTask(task)
        
        XCTAssertEqual(questStore.message, [.updateTask(task), .updateTask(task)])
    }
    
    
    func test_updateTasks_throwsErrorWhenStoreAddingTaskFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))
        
        await XCTAssertThrowsErrorAsync(try await sut.updateTask(uniqueTask()), stubError)
    }
    
    func test_deleteTask_sendsRequestToStore() async throws {
        let timestamp = fixedDate()
        let task = uniqueTask()
        let (sut, store) = makeSUT()
        
        try await sut.deleteTask(task)
        
        XCTAssertEqual(store.message, [.deleteTask(task)])
    }
    
    func test_deleteTask_throwsErrorWhenStoreUpdatesFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))
        
        await XCTAssertThrowsErrorAsync(try await sut.deleteTask(uniqueTask()), stubError)
    }
    
    func test_getQuestByDate_throwsErrorOnRetrieveFailed() async throws {
        let stubError = NSError(domain: "Get quest error", code: 2)
        let (sut, _) = makeSUT(stubResult: .failure(stubError))
        
        await XCTAssertThrowsErrorAsync(try await sut.getQuest(by: fixedDate()), stubError)
    }
    
    func test_getQuestByDate_sendsGetQuestMessageToQuestStore() async throws {
        let timestamp = Date(timeIntervalSince1970: 92893423)
        let (sut, store) = makeSUT(stubResult: .success(uniqueQuest()))
        
        _ = try await sut.getQuest(by: timestamp)
        
        XCTAssertEqual(store.message, [.getQuestByDate(timestamp)])
    }
    
    func test_getQuestByDate_deliverNilOnStoreRetrieveNil() async throws {
        let (sut, _) = makeSUT(stubResult: .success(nil))
        
        let receivedQuest = try await sut.getQuest(by: fixedDate())
        
        XCTAssertNil(receivedQuest)
    }
    
    func test_getQuestByDate_deliversFoundQuest() async throws {
        let stubTasks = [uniqueTask(), uniqueTask(), completedTask()]
        
        let timestamp = Date(timeIntervalSince1970: 92893423)
        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: stubTasks)
        let (sut, _) = makeSUT(stubResult: .success(stubQuest))
        
        let receivedQuest = try await sut.getQuest(by: timestamp)
        
        XCTAssertEqual(receivedQuest, stubQuest)
    }
    
    func test_fetchQuestsInRange_throwsErrorOnRetrieveFailed() async throws {
        let stubError = anyNSError()
        let (sut, store) = makeSUT()
        store.stubQuestsInRangeResult = .failure(stubError)
        
        await XCTAssertThrowsErrorAsync(try await sut.fetchQuestsInRange(from: fixedDate(), to: fixedDate()), stubError)
    }
    
    func test_fetchQuestsInRange_sendsfetchQuestsInRangeMessageToQuestStore() async throws {
        let startDate = fixedDate()
        let endDate = fixedDate()
        let (sut, store) = makeSUT()
        store.stubQuestsInRangeResult = .success([])
        
        _ = try await sut.fetchQuestsInRange(from: startDate, to: endDate)
        
        XCTAssertEqual(store.message, [.fetchQuestsInRange(startDate, endDate)])
    }
    
    func test_fetchQuestsInRange_deliverEmptyArrayOnStoreRetrieveEmpty() async throws {
        let (sut, store) = makeSUT()
        store.stubQuestsInRangeResult = .success([])
        
        let receivedQuests = try await sut.fetchQuestsInRange(from: fixedDate(), to: fixedDate())
        
        XCTAssertEqual(receivedQuests, [])
    }
    
    func test_fetchQuestsInRange_deliverQuestsOnRetrieveSuccess() async throws {
        let quest1 = uniqueQuest()
        let quest2 = uniqueQuest()
        let (sut, store) = makeSUT()
        store.stubQuestsInRangeResult = .success([quest1, quest2])
        
        let receivedQuests = try await sut.fetchQuestsInRange(from: fixedDate(), to: fixedDate())
        
        XCTAssertEqual(receivedQuests, [quest1, quest2])
    }
        
    private func makeSUT(
        stubResult: Result<DailyQuest?, Error> = .success(nil),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (LocalQuestService, StubQuestStore) {
        let questStore = StubQuestStore(stubResult: stubResult)
        let sut = LocalQuestService(store: questStore)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(questStore, file: file, line: line)
        
        return (sut, questStore)
    }
}

private class StubQuestStore: QuestStore {
    private(set) var stubResult: Result<DailyQuest?, Error>
    var stubQuestsInRangeResult: Result<[DailyQuest]?, Error> = .success(nil)
    private(set) var message: [Message] = []
    
    enum Message: Equatable {
        case getLatestQuest
        case getQuestByDate(Date)
        case insert(DailyQuest)
        case updateTask(DailyTask)
        case addTask(String)
        case deleteTask(DailyTask)
        case fetchQuestsInRange(Date, Date)
    }
    
    init(stubResult: Result<DailyQuest?, Error>) {
        self.stubResult = stubResult
    }
    
    func getLatestQuest() throws -> DailyQuest? {
        message.append(.getLatestQuest)
        return try stubResult.get()
    }
    
    func getQuest(by date: Date) async throws -> DailyQuest? {
        message.append(.getQuestByDate(date))
        return try stubResult.get()
    }
    
    func insert(quest: DailyQuest) throws {
        message.append(.insert(quest))
        _ = try stubResult.get()
    }
    
    func updateTask(_ task: DailyTask) async throws {
        message.append(.updateTask(task))
        _ = try stubResult.get()
    }
    
    func addTask(_ task: DailyTask) async throws {
        message.append(.addTask(task.title))
        _ = try stubResult.get()
    }
    
    func deleteTask(_ task: DailyTask) throws {
        message.append(.deleteTask(task))
        _ = try stubResult.get()
    }
    
    func fetchQuestsInRange(from startDate: Date, to endDate: Date) async throws -> [DailyQuest]? {
        message.append(.fetchQuestsInRange(startDate, endDate))
        return try stubQuestsInRangeResult.get()
    }
}
