//
//  ChartViewModelTests.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 21/4/25.
//

import XCTest
@testable import QuestPresentation

final class ChartViewModelTests: XCTestCase {
    
    class MockDelegate: ChartViewModelDelegate {
        var shouldFail = false
        
        func getAllQuests(from startDate: Date, to endDate: Date) async throws -> [PresentationQuest] {
            if shouldFail { throw URLError(.badServerResponse) }
            
            let task1 = PresentationTask(id: "1", title: "", description: "", isCompleted: true, timestamp: startDate)
            let task2 = PresentationTask(id: "2", title: "", description: "", isCompleted: false, timestamp: startDate)
            let quest1 = PresentationQuest(id: "q1", timestamp: startDate, tasks: [task1, task2])
            
            let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: startDate)!
            let task3 = PresentationTask(id: "3", title: "", description: "", isCompleted: true, timestamp: nextDay)
            let quest2 = PresentationQuest(id: "q2", timestamp: nextDay, tasks: [task3])
            
            return [quest1, quest2]
        }
    }
    
    func test_loadData_success() async {
        let mock = MockDelegate()
        let vm = ChartViewModel(delegate: mock)
        let today = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        
        await vm.loadData(dateRange: [today, tomorrow])
        
        XCTAssertEqual(vm.data.count, 2)
        XCTAssertEqual(vm.data[0].completed, 1)
        XCTAssertEqual(vm.data[0].incomplete, 1)
        XCTAssertEqual(vm.data[1].completed, 1)
    }
    
    func test_loadData_error() async {
        let mock = MockDelegate()
        mock.shouldFail = true
        let vm = ChartViewModel(delegate: mock)
        let today = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        
        await vm.loadData(dateRange: [today, tomorrow])
        
        XCTAssertTrue(vm.isShowingError)
        XCTAssertTrue(vm.data.isEmpty)
    }
}
