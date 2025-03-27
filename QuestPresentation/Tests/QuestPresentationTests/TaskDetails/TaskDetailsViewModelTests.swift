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
        let (sut, delegate) = makeSUT(task: task)
        
        await sut.updateTask()
        
        XCTAssertTrue(delegate.isUpdateTaskCalled)
        XCTAssertEqual(delegate.updatingTask, task)
    }
    
    func testUpdateTask_isShowingErrorToTrue_updateTaskFailure() async {
        let task = anyPresentationTask()
        let (sut, _) = makeSUT(task: task, updateTaskResult: .failure(anyNSError()))
        
        XCTAssertFalse(sut.isShowingError)
        await sut.updateTask()
        XCTAssertTrue(sut.isShowingError)
    }
    
    func testIsEditIsFalse_taskTitleAndDescriptionUnChanged() {
        let task = PresentationTask(id: "id", title: "initial title", description: "initial descrip", isCompleted: false)
        
        let (sut, _) = makeSUT(task: task)
        
        XCTAssertEqual(sut.isEdited, false)
    }
    
    func testIsEditedTrue_taskTitleChanged()
    {
        let task = PresentationTask(id: "id", title: "initial title", description: "initial descrip", isCompleted: false)
        let (sut, _) = makeSUT(task: task)
        task.title = "new title"
        XCTAssertEqual(sut.isEdited, true)
    }
    
    func testIsEditedTrue_taskDescriptionChanged()
    {
        let task = PresentationTask(id: "id", title: "initial title", description: "initial descrip", isCompleted: false)
        let (sut, _) = makeSUT(task: task)
        task.description = "new descrip"
        XCTAssertEqual(sut.isEdited, true)
    }
    
    private func makeSUT(
        task: PresentationTask,
        updateTaskResult: Result<Void, Error> = .success(()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (TaskDetailsViewModel, StubDelegate)  {
        let spy = StubDelegate(updateTaskResult: updateTaskResult)
        let sut = TaskDetailsViewModel(task: task, delegate: spy)
        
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
    
    func updateTask(_ task: PresentationTask) async throws {
        isUpdateTaskCalled = true
        updatingTask = task
        return try updateTaskResult.get()
    }
}

func anyPresentationTask() -> PresentationTask {
    PresentationTask(id: "any", title: "Any Title", description: "", isCompleted: false)
}
