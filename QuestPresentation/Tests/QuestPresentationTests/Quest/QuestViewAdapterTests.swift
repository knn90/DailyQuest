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
    func test_getQuest_throwsErrorOnError() async {
        let stubError = NSError(domain: "Get daily task error", code: 1)
        let (sut, _) = makeSUT(getQuestResult: .failure(stubError))
    
        await XCTAssertThrowsErrorAsync(try await sut.getDailyTasks(), stubError)
        
    }
    
    func test_getQuest_returnsEmptyTasksArrayOnEmptyQuest() async throws {
        let emptyQuest = uniqueQuest(tasks: [])
        let (sut, _) = makeSUT(getQuestResult: .success(emptyQuest))
        
        let tasks = try await sut.getDailyTasks()
        XCTAssertTrue(tasks.isEmpty)
    }
    
    func test_getQuest_returnsNonEmptyTasksArrayOnNonEmptyQuest() async throws {
        let stubtasks = [uniqueTask(), uniqueTask()]
        let nonEmptyQuest = uniqueQuest(tasks: stubtasks)
        let (sut, _) = makeSUT(getQuestResult: .success(nonEmptyQuest))
        
        let tasks = try await sut.getDailyTasks()
        XCTAssertEqual(tasks, stubtasks.map{$0.toPresentationModel()})
    }
    
    private func makeSUT(
        getQuestResult: Result<DailyQuest, Error> = .failure(anyNSError()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (QuestViewAdapter, ServiceStub) {
        let serviceStub = ServiceStub(getQuestResult: getQuestResult)
        let sut = QuestViewAdapter(questService: serviceStub, taskService: serviceStub)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(serviceStub, file: file, line: line)
        
        return (sut, serviceStub)
    }
}

private final class ServiceStub: QuestService {
    private let getQuestResult: Result<DailyQuest, Error>
    
    init(getQuestResult: Result<DailyQuest, Error>) {
        self.getQuestResult = getQuestResult
    }
    
    func getQuest(date: Date) async throws -> DailyQuest {
        return try getQuestResult.get()
    }
    
    func addTask(title: String) async throws -> DailyTask {
        return uniquePresentationTask().toModel()
    }
}

extension ServiceStub: TaskService {
    func updateTask(_ task: QuestServices.DailyTask) async throws {
        
    }
}

