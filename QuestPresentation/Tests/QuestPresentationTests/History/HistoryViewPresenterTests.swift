//
//  HistoryViewPresenterTests.swift
//
//
//  Created by Khoi Nguyen on 4/12/24.
//

import Foundation

import XCTest
import QuestServices
@testable import QuestPresentation

final class HistoryViewPresenterTests: XCTestCase {
    func test_showQuest_updateTasksArray() {
        let (sut, viewData) = makeSUT()
        let tasks = [
            uniquePresentationTask(isCompleted: false), uniquePresentationTask(isCompleted: true), uniquePresentationTask(isCompleted: false)
        ]
        let quest = uniquePresentationQuest(tasks: tasks)
        sut.showQuest(quest)
        
        XCTAssertEqual(viewData.tasks, tasks)
        XCTAssertFalse(viewData.showEmptyTask)
    }
    
    func test_showEmptyQuest_updateTasksArrayToEmpty() {
        let (sut, viewData) = makeSUT()
        
        sut.showEmptyQuest()
        
        XCTAssertEqual(viewData.tasks, [])
        XCTAssertTrue(viewData.showEmptyTask)
    }
    
    private func makeSUT(
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (HistoryViewPresenter, HistoryViewModel) {
        let viewData = HistoryViewModel()
        let sut = HistoryViewPresenter(viewData: viewData)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(viewData, file: file, line: line)
        
        return (sut, viewData)
    }
}
