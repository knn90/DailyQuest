//
//  QuestViewAdapterTests.swift
//
//
//  Created by Khoi Nguyen on 24/10/24.
//

import Foundation
import XCTest
import QuestServices

@testable import QuestPresentation

final class QuestViewAdapterTests: XCTestCase {
    func test_getQuest_throwsErrorOnFailure() async {
        let stubError = NSError(domain: "Get daily task error", code: 1)
        let (sut, _) = makeSUT(getQuestResult: .failure(stubError))
    
        await XCTAssertThrowsErrorAsync(try await sut.getQuest(for: fixedDate()), stubError)
    }
    
    func test_getQuest_returnsEmptyTasksArrayOnEmptyQuest() async throws {
        let emptyQuest = uniqueQuest(tasks: [])
        let (sut, _) = makeSUT(getQuestResult: .success(emptyQuest))
        
        let quest = try await sut.getQuest(for: fixedDate())
        XCTAssertEqual(quest?.tasks.isEmpty, true)
    }
    
    func test_getQuest_returnsNonEmptyTasksArrayOnNonEmptyQuest() async throws {
        let stubTasks = [uniqueTask(), uniqueTask()]
        let nonEmptyQuest = uniqueQuest(tasks: stubTasks)
        let (sut, _) = makeSUT(getQuestResult: .success(nonEmptyQuest))
        
        let quest = try await sut.getQuest(for: fixedDate())
        XCTAssertEqual(quest?.tasks, stubTasks.map{ $0.toPresentationModel() })
    }
    
    func test_getQuest_sendsMessageToService() async throws {
        let (sut, service) = makeSUT()
        
        _ = try await sut.getQuest(for: fixedDate())
        
        XCTAssertEqual(service.messages, [.getQuest])
    }
    
    func test_getQuestTwice_sendsMessageToServiceTwice() async throws {
        let (sut, service) = makeSUT()
        
        _ = try await sut.getQuest(for: fixedDate())
        _ = try await sut.getQuest(for: fixedDate())
        
        XCTAssertEqual(service.messages, [.getQuest, .getQuest])
    }
    
    func test_createQuest_sendAddQuestMessageToService() async throws {
        let quest = uniquePresentationQuest()
        let (sut, service) = makeSUT()
        
        _ = try await sut.createQuest(quest)
        
        XCTAssertEqual(service.messages, [.addQuest(quest.toModel())])
    }
    
    func test_createQuestTwice_sendsMessageToServiceTwice() async throws {
        let quest1 = uniquePresentationQuest()
        let quest2 = uniquePresentationQuest()
        let (sut, service) = makeSUT()
        
        _ = try await sut.createQuest(quest1)
        _ = try await sut.createQuest(quest2)
        
        XCTAssertEqual(service.messages, [.addQuest(quest1.toModel()), .addQuest(quest2.toModel())])
    }
    
    func test_createQuest_throwErrorOnServiceFailure() async throws {
        let stubError = NSError(domain: "Create Quest error", code: 14)
        let quest = uniquePresentationQuest()
        let (sut, _) = makeSUT(createQuestResult: .failure(stubError))
        
        await XCTAssertThrowsErrorAsync(try await sut.createQuest(quest), stubError)
    }

    func test_addTask_throwsErrorOnFailure() async throws {
        let stubError = NSError(domain: "Add task error", code: 14)
        let (sut, _) = makeSUT(addTaskResult: .failure(stubError))
    
        await XCTAssertThrowsErrorAsync(
            try await sut.addTask(title: "Any title", to: fixedDate()),
            stubError)
    }
    
    func test_addTask_returnTasksWithCorrectTitle() async throws {
        let taskTitle = "Task title"
        let stubTask = DailyTask(id: UUID().uuidString, title: taskTitle, description: "", createdAt: fixedDate(), isCompleted: false)
        let (sut, _) = makeSUT(addTaskResult: .success(stubTask))
    
        let task = try await sut.addTask(title: taskTitle, to: fixedDate())
        
        XCTAssertEqual(task.title, taskTitle)
    }
    
    func test_addTask_sendsMessageToService() async throws {
        let (sut, service) = makeSUT()
        let taskTitle = "task 1"
        _ = try await sut.addTask(title: taskTitle, to: fixedDate())
        
        XCTAssertEqual(service.messages, [.addTask(taskTitle)])
    }
    
    func test_addTaskTwice_sendsMessageToServiceTwice() async throws {
        let (sut, service) = makeSUT()
        
        let task1 = "task 1"
        let task2 = "task 2"
        _ = try await sut.addTask(title: task1, to: fixedDate())
        _ = try await sut.addTask(title: task2, to: fixedDate())
        
        XCTAssertEqual(service.messages, [.addTask(task1), .addTask(task2)])
    }
    
    func test_toggleTask_throwsErrorOnFailure() async throws {
        let stubError = NSError(domain: "toggle task error", code: 14)
        let (sut, _) = makeSUT(toggleTaskResult: .failure(stubError))
    
        await XCTAssertThrowsErrorAsync(try await sut.toggleTask(anyPresentationTask(), for: fixedDate()), stubError)
    }
    
    func test_toggleTask_doesNotThrowErrorOnSuccess() async throws {
        
        let (sut, _) = makeSUT(toggleTaskResult: .success(()))
    
        do {
            try await sut.toggleTask(anyPresentationTask(), for: fixedDate())
        } catch {
            XCTFail("Expect success, but throw \(error) instead")
        }
    }
    
    func test_toggleTask_sendsMessageToService() async throws {
        let (sut, service) = makeSUT()
        let task = uniquePresentationTask()
        let timestamp = fixedDate()
        try await sut.toggleTask(task, for: timestamp)
        
        XCTAssertEqual(service.messages, [.update(task.toModel(), timestamp)])
    }
    
    func test_toggleTaskTwice_sendsMessageToServiceTwice() async throws {
        let (sut, service) = makeSUT()
        
        let task1 = uniquePresentationTask()
        let task2 = uniquePresentationTask()
        let timestamp = fixedDate()
        try await sut.toggleTask(task1, for: timestamp)
        try await sut.toggleTask(task2, for: timestamp)
        
        XCTAssertEqual(service.messages, [.update(task1.toModel(), timestamp), .update(task2.toModel(), timestamp)])
    }
    
    func test_deleteTask_throwsErrorOnFailure() async throws {
        let stubError = NSError(domain: "delete task error", code: 14)
        let (sut, _) = makeSUT(deleteTaskResult: .failure(stubError))
    
        await XCTAssertThrowsErrorAsync(try await sut.deleteTask(anyPresentationTask(), from: fixedDate()), stubError)
    }
    
    func test_deleteTask_doesNotThrowErrorOnSuccess() async throws {
        
        let (sut, _) = makeSUT(deleteTaskResult: .success(()))
    
        do {
            try await sut.deleteTask(anyPresentationTask(), from: fixedDate())
        } catch {
            XCTFail("Expect success, but throw \(error) instead")
        }
    }
    
    func test_deleteTask_sendsMessageToService() async throws {
        let (sut, service) = makeSUT()
        let task = uniquePresentationTask()
        let timestamp = fixedDate()
        try await sut.deleteTask(task, from: timestamp)
        
        XCTAssertEqual(service.messages, [.delete(task.toModel(), timestamp)])
    }
    
    func test_deleteTaskTwice_sendsMessageToServiceTwice() async throws {
        let (sut, service) = makeSUT()
        
        let task1 = uniquePresentationTask()
        let task2 = uniquePresentationTask()
        let timestamp = fixedDate()
        try await sut.deleteTask(task1, from: timestamp)
        try await sut.deleteTask(task2, from: timestamp)
        
        XCTAssertEqual(service.messages, [.delete(task1.toModel(), timestamp), .delete(task2.toModel(), timestamp)])
    }
    
    private func makeSUT(
        getQuestResult: Result<DailyQuest, Error> = .success(uniqueQuest()),
        createQuestResult: Result<Void, Error> = .success(()),
        addTaskResult: Result<DailyTask, Error> = .success(uniqueTask()),
        toggleTaskResult: Result<Void, Error> = .success(()),
        deleteTaskResult: Result<Void, Error> = .success(()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (QuestViewAdapter, ServiceStub) {
        let serviceStub = ServiceStub(
            getQuestResult: getQuestResult, 
            createQuestResult: createQuestResult,
            addTaskResult: addTaskResult,
            toggleTaskResult: toggleTaskResult,
            deleteTaskResult: deleteTaskResult
        )
        let sut = QuestViewAdapter(questService: serviceStub, taskService: serviceStub)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(serviceStub, file: file, line: line)
        
        return (sut, serviceStub)
    }
}

private final class ServiceStub: QuestService {
    enum Message: Equatable {
        case getQuest
        case addQuest(DailyQuest)
        case addTask(String)
        case update(DailyTask, Date)
        case delete(DailyTask, Date)
    }
    
    private let getQuestResult: Result<DailyQuest, Error>
    private let createQuestResult: Result<Void, Error>
    private let addTaskResult: Result<DailyTask, Error>
    private let toggleTaskResult: Result<Void, Error>
    private let deleteTaskResult: Result<Void, Error>
    private(set) var messages = [Message]()
    
    init(
        getQuestResult: Result<DailyQuest, Error>,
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
    
    func getQuest(date: Date) async throws -> DailyQuest? {
        messages.append(.getQuest)
        return try getQuestResult.get()
    }
    
    func addQuest(quest: DailyQuest) async throws {
        messages.append(.addQuest(quest))
        return try createQuestResult.get()
    }
    
    func addTask(title: String, to date: Date) async throws -> DailyTask {
        messages.append(.addTask(title))
        return try addTaskResult.get()
    }
    
    func updateTask(_ task: DailyTask, for date: Date) async throws {
        messages.append(.update(task, date))
        return try toggleTaskResult.get()
    }
    
    func deleteTask(_ task: DailyTask, from date: Date) async throws {
        messages.append(.delete(task, date))
        return try deleteTaskResult.get()
    }
}

extension ServiceStub: TaskService {
    func updateTask(_ task: DailyTask) async throws {
        
    }
    
    func deleteTask(_ task: DailyTask) async throws {
        
    }
}

