//
//  TaskDetailsViewAdapterTests.swift
//
//
//  Created by Khoi Nguyen on 25/10/24.
//

import Foundation
import XCTest
import QuestServices

@testable import QuestPresentation

final class TaskDetailsViewAdapterTests: XCTestCase {
    
//    func test_updateTask_throwsErrorOnFailure() async throws {
//        let stubError = NSError(domain: "toggle task error", code: 14)
//        let (sut, _) = makeSUT(updateTaskResult: .failure(stubError))
//    
//        await XCTAssertThrowsErrorAsync(try await sut.updateTask(anyPresentationTask()), stubError)
//    }
//    
//    func test_updateTask_doesNotThrowErrorOnSuccess() async throws {
//        
//        let (sut, _) = makeSUT(updateTaskResult: .success(()))
//    
//        do {
//            try await sut.updateTask(anyPresentationTask())
//        } catch {
//            XCTFail("Expect success, but throw \(error) instead")
//        }
//    }
//    
//    func test_updateTask_sendsMessageToService() async throws {
//        let (sut, service) = makeSUT()
//        let task = uniquePresentationTask()
//        try await sut.updateTask(task)
//        
//        XCTAssertEqual(service.messages, [.update(task.toModel())])
//    }
//    
//    func test_updateTaskTwice_sendsMessageToServiceTwice() async throws {
//        let (sut, service) = makeSUT()
//        
//        let task1 = uniquePresentationTask()
//        let task2 = uniquePresentationTask()
//        try await sut.updateTask(task1)
//        try await sut.updateTask(task2)
//        
//        XCTAssertEqual(service.messages, [.update(task1.toModel()), .update(task2.toModel())])
//    }
    
    private func makeSUT(
        updateTaskResult: Result<Void, Error> = .success(()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (TaskDetailsViewAdapter, ServiceStub) {
        let serviceStub = ServiceStub(
            updateTaskResult: updateTaskResult
        )
        let sut = TaskDetailsViewAdapter(taskService: serviceStub)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(serviceStub, file: file, line: line)
        
        return (sut, serviceStub)
    }
}

private final class ServiceStub: TaskService {
    enum Message: Equatable {
        case update(DailyTask)
    }
    
    private let updateTaskResult: Result<Void, Error>
    private(set) var messages = [Message]()
    
    init(
        updateTaskResult: Result<Void, Error>
    ) {
        self.updateTaskResult = updateTaskResult
    }
    
    func updateTask(_ task: DailyTask) async throws {
        messages.append(.update(task))
        return try updateTaskResult.get()
    }
    
    func deleteTask(_ task: DailyTask) async throws {
    }
}
