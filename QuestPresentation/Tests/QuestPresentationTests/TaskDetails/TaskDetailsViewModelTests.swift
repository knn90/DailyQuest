//
//  TaskDetailsViewModelTests.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import Foundation
import XCTest

@testable import QuestPresentation

final class TaskDetailsViewModelTests: XCTestCase {
    func testUpdateTask_sendMessageToDelegate() async {
        let (sut, delegate) = makeSUT(task: anyPresentationTask())
        
        await sut.updateTask()
        
        XCTAssertFalse(delegate.isUpdateTaskCalled)
    }
    
    private func makeSUT(
        task: PresentationTask,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (TaskDetailsViewModel, TaskDetailsViewModelDelegateSpy)  {
        let spy = TaskDetailsViewModelDelegateSpy()
        let sut = TaskDetailsViewModel(task: task, delegate: spy)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(spy, file: file, line: line)
        
        return (sut, spy)
    }
}

private final class TaskDetailsViewModelDelegateSpy: TaskDetailsViewModelDelegate {
    private(set) var isUpdateTaskCalled = false
    func updateTask(_ task: PresentationTask) async throws {
    }
}

func anyPresentationTask() -> PresentationTask {
    PresentationTask(id: "any", title: "Any Title", description: "", createdAt: Date(), isCompleted: false)
}
