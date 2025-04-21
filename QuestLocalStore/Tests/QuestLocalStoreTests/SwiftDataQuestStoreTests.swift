//
//  SwiftDataQuestStoreTests.swift
//  DailyQuestTests
//
//  Created by Khoi Nguyen on 13/5/24.
//

import Foundation
import XCTest
import QuestServices

@testable import QuestLocalStore

final class SwiftDataQuestStoreTests: XCTestCase {
    
    func test_getLatestQuest_returnNilOnEmptyStore() async throws {
        let sut = try makeSUT()
        
        let localQuest = try await sut.getLatestQuest()
        XCTAssertNil(localQuest)
    }
    
    func test_getLatestQuestTwice_OnEmptyStore_staysEmpty() async throws {
        let sut = try makeSUT()
        
        let firstRetrieval = try await sut.getLatestQuest()
        XCTAssertNil(firstRetrieval)
        
        let secondRetrieval = try await sut.getLatestQuest()
        XCTAssertNil(secondRetrieval)
    }
    
    func test_getLatestQuest_returnInsertedQuestOnNonEmptyStore() async throws {
        let insertingQuest = uniqueQuest()
        let sut = try makeSUT()
        
        try await sut.insert(quest: insertingQuest)
        let insertedQuest = try await sut.getLatestQuest()
        
        XCTAssertEqual(insertedQuest, insertingQuest)
    }
    
    func test_getLatestQuest_returnLastInsertedQuestOnNonEmptyStore() async throws {
        let oldTimestamp = fixedDate()
        let oldQuest = uniqueQuest(timestamp: oldTimestamp)
        let latesTimestamp = oldTimestamp.add(days: 1)
        let latestQuest = uniqueQuest(timestamp: latesTimestamp)
        
        let sut = try makeSUT()
        
        try await sut.insert(quest: oldQuest)
        try await sut.insert(quest: latestQuest)
        let retrievedQuest = try await sut.getLatestQuest()
        
        XCTAssertEqual(retrievedQuest, latestQuest)
    }
    
    func test_getLatestQuestTwice_OnNonEmptyStore_doesNotHaveAnySideEffect() async throws {
        let timestamp = Date(timeIntervalSince1970: 9383202462)
        let insertingQuest = uniqueQuest(timestamp: timestamp)
        let sut = try makeSUT()
        
        try await sut.insert(quest: insertingQuest)
        
        let firstRetrieval = try await sut.getLatestQuest()
        XCTAssertEqual(firstRetrieval, insertingQuest)
        
        let secondRetrieval = try await sut.getLatestQuest()
        XCTAssertEqual(secondRetrieval, insertingQuest)
    }
    
    func test_insertToEmptyStore_savesQuestSuccessful() async throws {
        let timestamp = Date(timeIntervalSince1970: 947239357230)
        let tasks = [uniqueTask(), uniqueTask()]
        let insertingQuest = uniqueQuest(timestamp: timestamp, tasks: tasks)
        let sut = try makeSUT()
        
        let beforeInsertion = try await sut.getLatestQuest()
        XCTAssertNil(beforeInsertion)
        
        try await sut.insert(quest: insertingQuest)
        let afterInsertion = try await sut.getLatestQuest()
        XCTAssertNotNil(afterInsertion)
        XCTAssertEqual(afterInsertion?.tasks.count, tasks.count)
        XCTAssertTrue(afterInsertion!.tasks.contains(tasks.first!))
        XCTAssertTrue(afterInsertion!.tasks.contains(tasks.last!))
    }
    
    func test_insertQuestTwice_savesQuestSuccessful() async throws {
        let sut = try makeSUT()
        
        let beforeInsertion = try await sut.retrieveAllQuest()
        XCTAssertTrue(beforeInsertion.isEmpty)
        
        // First Insertion
        try await sut.insert(quest: uniqueQuest(timestamp: Date.random(), tasks: [uniqueTask(), uniqueTask()]))
        var quests = try await sut.retrieveAllQuest()
        var tasks = try await sut.retrieveAllTask()
        XCTAssertEqual(quests.count, 1)
        XCTAssertEqual(tasks.count, 2)
        
        // Second Insertion
        try await sut.insert(quest: uniqueQuest(timestamp: Date.random(), tasks: [uniqueTask(), uniqueTask(), uniqueTask()]))
        quests = try await sut.retrieveAllQuest()
        tasks = try await sut.retrieveAllTask()
        XCTAssertEqual(quests.count, 2)
        XCTAssertEqual(tasks.count, 5)
    }
    
    func test_addTask_throwsQuestNotFoundErrorOnEmptyStore() async throws {
        let sut = try makeSUT()
        
        await XCTAssertThrowsErrorAsync(try await sut.addTask(uniqueTask()), SwiftDataQuestStore.Error.questNotFound)
    }
    
    func test_addTask_appendTaskToTaskArray() async throws {
        let questId = "questId"
        let timestamp = Date(timeIntervalSince1970: 9348289582)
        let sut = try makeSUT()
        
        let oldQuest = anyQuest(id: questId, timestamp: timestamp, tasks: [])
        try await sut.insert(quest: oldQuest)
        
        let task1 = anyTask(title: "Task 1")
        try await sut.addTask(task1)
        
        let updatedQuest = try await sut.getLatestQuest()
        XCTAssertEqual(updatedQuest?.id, oldQuest.id)
        XCTAssertEqual(updatedQuest?.timestamp, oldQuest.timestamp)
        XCTAssertEqual(updatedQuest?.tasks.last, task1)
        
        let task2 = anyTask(title: "Task 2")
        try await sut.addTask(task2)
        let updatedQuest2 = try await sut.getLatestQuest()
        XCTAssertEqual(updatedQuest2?.id, oldQuest.id)
        XCTAssertEqual(updatedQuest2?.timestamp, oldQuest.timestamp)
        XCTAssertEqual(updatedQuest2?.tasks.count, 2)
        XCTAssertEqual(Set(updatedQuest2?.tasks ?? []), [task1, task2])
        
        let task3 = anyTask(title: "Task 3")
        try await sut.addTask(task3)
        let updatedQuest3 = try await sut.getLatestQuest()
        XCTAssertEqual(updatedQuest3?.id, oldQuest.id)
        XCTAssertEqual(updatedQuest3?.timestamp, oldQuest.timestamp)
        XCTAssertEqual(updatedQuest3?.tasks.count, 3)
        XCTAssertEqual(Set(updatedQuest3?.tasks ?? []), [task1, task2, task3])
    }
    
    func test_updateTask_throwsQuestNotFoundErrorOnEmptyStore() async throws {
        let sut = try makeSUT()
        
        await XCTAssertThrowsErrorAsync(try await sut.updateTask(uniqueTask()), SwiftDataQuestStore.Error.questNotFound)
    }
    
    func test_updateTask_throwsTaskNotFoundErrorOnEmptyQuest() async throws {
        let sut = try makeSUT()
        let timestamp = Date(timeIntervalSince1970: 9348289582)
        try await sut.insert(quest: emptyQuest(timestamp: timestamp))
        
        await XCTAssertThrowsErrorAsync(try await sut.updateTask(uniqueTask()), SwiftDataQuestStore.Error.taskNotFound)
    }
    
    func test_updateTask_overrideCurrentTaskWithLatestOne() async throws {
        let sut = try makeSUT()
        let task = uniqueTask()
        let updatedTask = DailyTask(id: task.id, title: "updatedTask", description: "updatedDescription", isCompleted: true, timestamp: Date())
        let timestamp = Date(timeIntervalSince1970: 9348289582)
        let quest = uniqueQuest(timestamp: timestamp, tasks: [task])
        try await sut.insert(quest: quest)
        
        let insertedQuest = try await sut.getLatestQuest()
        XCTAssertNotNil(insertedQuest)
        XCTAssertEqual(insertedQuest?.tasks.isEmpty, false)
        
        try await sut.updateTask(updatedTask)
        let receivedQuest = try await sut.getLatestQuest()
        XCTAssertNotNil(receivedQuest?.tasks)
        XCTAssertEqual(receivedQuest?.tasks.isEmpty, false)
        XCTAssertEqual(receivedQuest?.tasks.first, updatedTask)
    }
    
    func test_deleteTask_throwsQuestNotFoundErrorOnEmptyStore() async throws {
        let sut = try makeSUT()
        
        await XCTAssertThrowsErrorAsync(try await sut.deleteTask(uniqueTask()), SwiftDataQuestStore.Error.questNotFound)
    }
    
    func test_deleteTask_throwsTaskNotFoundErrorOnEmptyQuest() async throws {
        let sut = try makeSUT()
        let timestamp = Date(timeIntervalSince1970: 9348289582)
        try await sut.insert(quest: emptyQuest(timestamp: timestamp))
        
        await XCTAssertThrowsErrorAsync(try await sut.deleteTask(uniqueTask()), SwiftDataQuestStore.Error.taskNotFound)
    }
    
    func test_deleteTask_remoteCorrectTaskFromTheQuest() async throws {
        let sut = try makeSUT()
        let task1 = uniqueTask()
        let task2 = completedTask()
        let task3 = completedTask()
        let timestamp = Date(timeIntervalSince1970: 9348289582)
        let quest = uniqueQuest(timestamp: timestamp, tasks: [task1, task2, task3])
        try await sut.insert(quest: quest)
        
        let insertedQuest = try await sut.getLatestQuest()
        XCTAssertEqual(insertedQuest?.tasks.contains(task1), true)
        XCTAssertEqual(insertedQuest?.tasks.contains(task2), true)
        XCTAssertEqual(insertedQuest?.tasks.contains(task3), true)
        
        
        try await sut.deleteTask(task1)
        var receivedQuest = try await sut.getLatestQuest()
        XCTAssertEqual(receivedQuest?.tasks.contains(task2), true)
        XCTAssertEqual(receivedQuest?.tasks.contains(task3), true)
        
        try await sut.deleteTask(task3)
        receivedQuest = try await sut.getLatestQuest()
        XCTAssertEqual(receivedQuest?.tasks.contains(task2), true)
        
        try await sut.deleteTask(task2)
        receivedQuest = try await sut.getLatestQuest()
        XCTAssertEqual(receivedQuest?.tasks, [])
    }
    
    func test_getQuestByDate_returnNilOnEmptyStore() async throws {
        let sut = try makeSUT()
        
        let localQuest = try await sut.getQuest(by: fixedDate())
        XCTAssertNil(localQuest)
    }
    
    func test_getQuestByDateTwice_OnEmptyStore_staysEmpty() async throws {
        let sut = try makeSUT()
        
        let firstRetrieval = try await sut.getQuest(by: fixedDate())
        XCTAssertNil(firstRetrieval)
        
        let secondRetrieval = try await sut.getQuest(by: fixedDate())
        XCTAssertNil(secondRetrieval)
    }
    
    func test_getQuestByDate_returnInsertedQuestOnNonEmptyStore() async throws {
        let timestamp = Date(timeIntervalSince1970: 9383456362)
        let insertingQuest = uniqueQuest(timestamp: timestamp)
        let sut = try makeSUT()
        
        try await sut.insert(quest: insertingQuest)
        let insertedQuest = try await sut.getQuest(by: timestamp)
        
        XCTAssertEqual(insertedQuest, insertingQuest)
    }
    
    func test_getQuestByDate_returnsQuestWithCorrectTimestamp() async throws {
        let oldTimestamp = fixedDate()
        let oldQuest = uniqueQuest(timestamp: oldTimestamp)
        let latesTimestamp = oldTimestamp.add(days: 1)
        let latestQuest = uniqueQuest(timestamp: latesTimestamp)
        
        let sut = try makeSUT()
        
        try await sut.insert(quest: latestQuest)
        try await sut.insert(quest: oldQuest)
        
        var retrievedQuest = try await sut.getQuest(by: oldTimestamp)
        XCTAssertEqual(retrievedQuest, oldQuest)
        
        retrievedQuest = try await sut.getQuest(by: latesTimestamp)
        XCTAssertEqual(retrievedQuest, latestQuest)
    }
    
    func test_getQuestByDateTwice_OnNonEmptyStore_doesNotHaveAnySideEffect() async throws {
        let timestamp = Date(timeIntervalSince1970: 9383202462)
        let insertingQuest = uniqueQuest(timestamp: timestamp)
        let sut = try makeSUT()
        
        try await sut.insert(quest: insertingQuest)
        
        let firstRetrieval = try await sut.getQuest(by: timestamp)
        XCTAssertEqual(firstRetrieval, insertingQuest)
        
        let secondRetrieval = try await sut.getQuest(by: timestamp)
        XCTAssertEqual(secondRetrieval, insertingQuest)
    }
    
    func test_getAllQuests_returnsQuestsInDateRange() async throws {
        let startDate = Date(timeIntervalSince1970: 9383202462)
        let endDate = startDate.addingTimeInterval(86400 * 2)
        
        let quest1 = uniqueQuest(timestamp: startDate)
        let quest2 = uniqueQuest(timestamp: startDate.addingTimeInterval(86400))
        let quest3 = uniqueQuest(timestamp: endDate.addingTimeInterval(1))
        
        let sut = try makeSUT()
        
        try await sut.insert(quest: quest1)
        try await sut.insert(quest: quest2)
        try await sut.insert(quest: quest3)
        
        let quests = try await sut.getAllQuests(from: startDate, to: endDate)
        
        XCTAssertEqual(quests?.count, 2)
        XCTAssertTrue(quests?.contains(where: { $0.timestamp == quest1.timestamp }) ?? false)
        XCTAssertTrue(quests?.contains(where: { $0.timestamp == quest2.timestamp }) ?? false)
        XCTAssertFalse(quests?.contains(where: { $0.timestamp == quest3.timestamp }) ?? true)
    }
    
    func test_getAllQuests_returnsNilIfNoQuestsInRange() async throws {
        let startDate = Date(timeIntervalSince1970: 9383202462)
        let endDate = startDate.addingTimeInterval(86400 * 2)
        
        let sut = try makeSUT()
        
        let quests = try await sut.getAllQuests(from: startDate, to: endDate)
        
        XCTAssertNil(quests)
    }
    
    private func makeSUT(
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> SwiftDataQuestStore {
        let sut = try SwiftDataQuestStore(inMemoryOnly: true)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        
        return sut
    }
}
