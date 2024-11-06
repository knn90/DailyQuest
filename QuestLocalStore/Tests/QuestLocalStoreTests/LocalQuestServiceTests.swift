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
    func test_getTodayQuest_throwsErrorOnRetrieveFailed() async throws {
        let stubError = NSError(domain: "Get quest error", code: 2)
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        let date = Date(timeIntervalSince1970: 92893423)
        await XCTAssertThrowsErrorAsync(try await sut.getQuest(date: date), stubError)
    }

    func test_getTodayQuest_sendsRetrieveMessageToQuestStore_OnRetrieveWithSameDate() async throws {
        let stubTasks = [uniqueTask(), uniqueTask(), completedTask()]

        let timestamp = Date(timeIntervalSince1970: 92893423)
        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: stubTasks)
        let (sut, store) = makeSUT(stubResult: .success(stubQuest))

        _ = try await sut.getQuest(date: timestamp)

        XCTAssertEqual(store.message, [.retrieve])
    }

    func test_getTodayQuest_deliverNilOnStoreRetrieveNil() async throws {
        let (sut, _) = makeSUT(stubResult: .success(nil))

        let receivedQuest = try await sut.getQuest(date: Date())

        XCTAssertNil(receivedQuest)
    }
    
    func test_getTodayQuest_deliverExistingDailyQuestOnRetrieveSuccessWithSameDate() async throws {
        let stubTasks = [uniqueTask(), uniqueTask(), completedTask()]

        let timestamp = Date(timeIntervalSince1970: 92893423)
        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: stubTasks)
        let (sut, _) = makeSUT(stubResult: .success(stubQuest))

        let receivedQuest = try await sut.getQuest(date: timestamp)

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

        _ = try await sut.addTask(title: title, to: fixedDate())
            
        XCTAssertEqual(questStore.message, [.addTask(title)])
    }

    func test_addTaskTwice_sendsAddTaskMessageToQuestStoreTwice() async throws {
        let title = "any title"
        let (sut, questStore) = makeSUT()

        _ = try await sut.addTask(title: title, to: fixedDate())
        _ = try await sut.addTask(title: title, to: fixedDate())

        XCTAssertEqual(questStore.message, [.addTask(title), .addTask(title)])
    }


    func test_addTasks_throwsErrorWhenStoreAddingTaskFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        await XCTAssertThrowsErrorAsync(try await sut.addTask(title: "any title", to: fixedDate()), stubError)
    }
    
    func test_updateTask_sendsAddTaskMessageToQuestStore() async throws {
        let task = uniqueTask()
        let date = fixedDate()
        let (sut, questStore) = makeSUT()

        _ = try await sut.updateTask(task, for: date)
            
        XCTAssertEqual(questStore.message, [.updateTask(task, date)])
    }

    func test_updateTaskTwice_sendsAddTaskMessageToQuestStoreTwice() async throws {
        let task = uniqueTask()
        let date = fixedDate()
        let (sut, questStore) = makeSUT()

        _ = try await sut.updateTask(task, for: date)
        _ = try await sut.updateTask(task, for: date)

        XCTAssertEqual(questStore.message, [.updateTask(task, date), .updateTask(task, date)])
    }


    func test_updateTasks_throwsErrorWhenStoreAddingTaskFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        await XCTAssertThrowsErrorAsync(try await sut.updateTask(uniqueTask(), for: fixedDate()), stubError)
    }
    
    func test_deleteTask_sendsRequestToStore() async throws {
        let timestamp = fixedDate()
        let task = uniqueTask()
        let (sut, store) = makeSUT()

        try await sut.deleteTask(task, from: timestamp)

        XCTAssertEqual(store.message, [.deleteTask(task, timestamp)])
    }

    func test_deleteTask_throwsErrorWhenStoreUpdatesFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        await XCTAssertThrowsErrorAsync(try await sut.deleteTask(uniqueTask(), from: fixedDate()), stubError)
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
    private(set) var message: [Message] = []

    enum Message: Equatable {
        case retrieve
        case insert(DailyQuest)
        case updateTask(DailyTask, Date)
        case addTask(String)
        case deleteTask(DailyTask, Date)
    }

    init(stubResult: Result<DailyQuest?, Error>) {
        self.stubResult = stubResult
    }

    func retrieve(date: Date) throws -> DailyQuest? {
        message.append(.retrieve)
        return try stubResult.get()
    }

    func insert(quest: DailyQuest) throws {
        message.append(.insert(quest))
        _ = try stubResult.get()
    }

    func updateTask(_ task: DailyTask, for date: Date) async throws {
        message.append(.updateTask(task, date))
        _ = try stubResult.get()
    }

    func addTask(_ task: DailyTask, to date: Date) throws {
        message.append(.addTask(task.title))
        _ = try stubResult.get()
    }
    
    func deleteTask(_ task: DailyTask, from date: Date) async throws {
        message.append(.deleteTask(task, date))
        _ = try stubResult.get()
    }
}
