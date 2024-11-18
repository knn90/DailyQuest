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
    
    func test_updateTask_throwsErrorOnFailure() async throws {
        let stubError = NSError(domain: "toggle task error", code: 14)
        let (sut, _) = makeSUT(updateTaskResult: .failure(stubError))
    
        await XCTAssertThrowsErrorAsync(try await sut.updateTask(anyPresentationTask(), for: fixedDate()), stubError)
    }
    
    func test_updateTask_doesNotThrowErrorOnSuccess() async throws {
        
        let (sut, _) = makeSUT(updateTaskResult: .success(()))
    
        do {
            try await sut.updateTask(anyPresentationTask(), for: fixedDate())
        } catch {
            XCTFail("Expect success, but throw \(error) instead")
        }
    }
    
    func test_updateTask_sendsMessageToService() async throws {
        let (sut, service) = makeSUT()
        let task = uniquePresentationTask()
        try await sut.updateTask(task, for: fixedDate())
        
        XCTAssertEqual(service.messages, [.update(task.toModel(), fixedDate())])
    }
    
    func test_updateTaskTwice_sendsMessageToServiceTwice() async throws {
        let (sut, service) = makeSUT()
        
        let task1 = uniquePresentationTask()
        let task2 = uniquePresentationTask()
        try await sut.updateTask(task1, for: fixedDate())
        try await sut.updateTask(task2, for: fixedDate())
        
        XCTAssertEqual(service.messages, [.update(task1.toModel(), fixedDate()), .update(task2.toModel(), fixedDate())])
    }
    
    private func makeSUT(
        updateTaskResult: Result<Void, Error> = .success(()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (TaskDetailsViewAdapter, QuestServiceStub) {
        let serviceStub = QuestServiceStub(
            getQuestResult: .success(uniqueQuest()),
            createQuestResult: .success(()),
            addTaskResult: .success(uniqueTask()),
            toggleTaskResult: updateTaskResult,
            deleteTaskResult: .success(())
        )
        let sut = TaskDetailsViewAdapter(questService: serviceStub)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(serviceStub, file: file, line: line)
        
        return (sut, serviceStub)
    }
}
