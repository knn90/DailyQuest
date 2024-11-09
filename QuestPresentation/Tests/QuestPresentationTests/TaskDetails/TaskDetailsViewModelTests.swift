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
    func testUpdateTask_sendMessageToDelegateWithCorrectTask() async {
        let task = anyPresentationTask()
        let (sut, delegate) = makeSUT(today: fixedDate(), task: task)
        
        await sut.updateTask()
        
        XCTAssertTrue(delegate.isUpdateTaskCalled)
        XCTAssertEqual(delegate.updatingTask, task)
    }
    
    func testUpdateTask_isShowingErrorToTrue_updateTaskFailure() async {
        let task = anyPresentationTask()
        let (sut, _) = makeSUT(today: fixedDate(), task: task, updateTaskResult: .failure(anyNSError()))
        
        XCTAssertFalse(sut.isShowingError)
        await sut.updateTask()
        XCTAssertTrue(sut.isShowingError)
    }
    
    private func makeSUT(
        today: Date,
        task: PresentationTask,
        updateTaskResult: Result<Void, Error> = .success(()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (TaskDetailsViewModel, StubDelegate)  {
        let spy = StubDelegate(updateTaskResult: updateTaskResult)
        let sut = TaskDetailsViewModel(task: task, delegate: spy, todayProvider: { today })
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(spy, file: file, line: line)
        
        return (sut, spy)
    }
}

private final class StubDelegate: TaskDetailsViewModelDelegate {
    private(set) var isUpdateTaskCalled = false
    private(set) var updatingTask: PresentationTask?
    private(set) var updateTaskResult: Result<Void, Error>
    
    init(updateTaskResult: Result<Void, Error>) {
        self.updateTaskResult = updateTaskResult
    }
    
    func updateTask(_ task: PresentationTask, for date: Date) async throws {
        isUpdateTaskCalled = true
        updatingTask = task
        return try updateTaskResult.get()
    }
}

func anyPresentationTask() -> PresentationTask {
    PresentationTask(id: "any", title: "Any Title", description: "", createdAt: Date(), isCompleted: false)
}
