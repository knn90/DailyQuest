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
    func test_getTodayQuest_throwsErrorOnRetrieveFailed() throws {
        let stubError = NSError(domain: "Get quest error", code: 2)
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        let date = Date(timeIntervalSince1970: 92893423)
        XCTAssertThrowsError(try sut.getQuest(date: date)) { receivedError in
            XCTAssertEqual(receivedError as NSError, stubError)
        }
    }

    func test_getTodayQuest_sendsRetrieveMessageToQuestStore_OnRetrieveWithSameDate() throws {
        let stubTasks = [uniqueTask(), uniqueTask(), completedTask()]

        let timestamp = Date(timeIntervalSince1970: 92893423)
        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: stubTasks)
        let (sut, store) = makeSUT(stubResult: .success(stubQuest))

        _ = try sut.getQuest(date: timestamp)

        XCTAssertEqual(store.message, [.retrieve])
    }

    func test_getTodayQuest_deliverNilOnStoreRetrieveNil() throws {
        let (sut, _) = makeSUT(stubResult: .success(nil))

        let receivedQuest = try sut.getQuest(date: Date())

        XCTAssertNil(receivedQuest)
    }
    
    func test_getTodayQuest_deliverExistingDailyQuestOnRetrieveSuccessWithSameDate() throws {
        let stubTasks = [uniqueTask(), uniqueTask(), completedTask()]

        let timestamp = Date(timeIntervalSince1970: 92893423)
        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: stubTasks)
        let (sut, _) = makeSUT(stubResult: .success(stubQuest))

        let receivedQuest = try sut.getQuest(date: timestamp)

        XCTAssertEqual(receivedQuest, stubQuest)
    }
    
    func test_addQuest_insertsNewQuestToStore() throws {
        let (sut, store) = makeSUT()
        let quest = uniqueQuest()
        
        try sut.addQuest(quest: quest)
        
        XCTAssertEqual(store.message, [.insert(quest)])
    }
    
    func test_addQuest_throwsErrorWhenStoreAddingQuestFailed() {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        XCTAssertThrowsError(try sut.addQuest(quest: uniqueQuest())) { receivedError in
            XCTAssertEqual(receivedError as NSError, stubError)
        }
    }


//    func test_getTodayQuest_sendsUpdateMessageToQuestStore_OnRetrieveWithDifferentDate() throws {
//        let stubTasks = [uniqueTask(), uniqueTask(), uniqueTask()]
//        let stubQuest = uniqueQuest(timestamp: fixedDate(),tasks: stubTasks)
//        let (sut, questStore) = makeSUT(stubResult: .success(stubQuest))
//
//        _ = try sut.getQuest(date: Date(timeIntervalSince1970: 49823284))
//
//        XCTAssertEqual(questStore.message, [.retrieve, .reset])
//    }
//
//    func test_getTodayQuest_deliverExistingDailyQuestOnRetrieveSuccessWithDifferentDate() throws {
//        let stubTask = completedTask()
//        let timestamp = Date(timeIntervalSince1970: 92893423)
//        let stubQuest = uniqueQuest(timestamp: timestamp, tasks: [stubTask])
//        let (sut, _) = makeSUT(stubResult: .success(stubQuest))
//
//
//        let anotherDateTimestamp = Date(timeIntervalSince1970: 563483739)
//        let receivedQuest = try sut.getQuest(date: anotherDateTimestamp)
//
//        XCTAssertEqual(receivedQuest?.tasks.first?.title, stubTask.title)
//        XCTAssertEqual(receivedQuest?.tasks.first?.description, stubTask.description)
//        XCTAssertEqual(receivedQuest?.tasks.first?.isCompleted, false)
//    }
//
//    func test_getTodayQuest_deliverNewDailyQuestWithEmptyTaskWhenRetrieveReturnsNil() throws {
//        let (sut, questStore) = makeSUT(stubResult: .success(nil))
//        
//        let date = Date(timeIntervalSince1970: 92893423)
//        let receivedQuest = try sut.getQuest(date: date)
//
//        XCTAssertEqual(questStore.message, [.retrieve, .insert])
//        XCTAssertEqual(receivedQuest?.id.isEmpty, false)
//        XCTAssertEqual(receivedQuest?.tasks, [])
//    }

    func test_addTask_sendsAddTaskMessageToQuestStore() throws {
        let title = "any title"
        let (sut, questStore) = makeSUT()

        _ = try sut.addTask(title: title, to: fixedDate())
            
        XCTAssertEqual(questStore.message, [.addTask(title)])
    }

    func test_addTaskTwice_sendsAddTaskMessageToQuestStoreTwice() throws {
        let title = "any title"
        let (sut, questStore) = makeSUT()

        _ = try sut.addTask(title: title, to: fixedDate())
        _ = try sut.addTask(title: title, to: fixedDate())

        XCTAssertEqual(questStore.message, [.addTask(title), .addTask(title)])
    }


    func test_addTasks_throwsErrorWhenStoreAddingTaskFailed() {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        XCTAssertThrowsError(try sut.addTask(title: "any title", to: fixedDate())) { receivedError in
            XCTAssertEqual(receivedError as NSError, stubError)
        }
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
        case update
        case addTask(String)
        case reset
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

    func update(quest: DailyQuest) throws {
        message.append(.update)
        _ = try stubResult.get()
    }

    func addTask(_ task: DailyTask, to date: Date) throws {
        message.append(.addTask(task.title))
        _ = try stubResult.get()
    }

    func reset(quest: DailyQuest) throws -> DailyQuest {
        message.append(.reset)
        return DailyQuest(id: quest.id, timestamp: quest.timestamp, tasks: quest.tasks.map{ DailyTask(id: $0.id, title: $0.title, description: $0.description, createdAt: $0.createdAt, isCompleted: false)})
    }
}
