//
//  StreakCountViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import XCTest

@testable import QuestPresentation

final class StreakCountViewAdapterTest: XCTestCase {
    
    func test_getStreakCount_doesNotSendMessage_lastOpenedDateIsToday() async {
        let today = fixedDate()
        let (sut, service, _) = await makeSUT(lastOpenedDate: today, today: today)
        
        await sut.getStreakCount()
        XCTAssertTrue(service.messages.isEmpty)
    }
    
    func test_getStreakCount_SendGetQuestMessage_lastOpenedDateNotYesterday() async {
        let today = fixedDate()
        let notYesterday = today.add(days: -2)
        let (sut, service, _) = await makeSUT(lastOpenedDate: notYesterday, today: today)
        
        await sut.getStreakCount()
        XCTAssertTrue(service.messages.isEmpty)
    }
    
    func test_getStreakCount_SendGetQuestMessage_lastOpenedDateIsYesterday() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let (sut, service, _) = await makeSUT(lastOpenedDate: yesterday, today: today)
        
        await sut.getStreakCount()
        XCTAssertEqual(service.messages, [.getQuest])
    }
    
    func test_getStreakCount_lastOpenedDateIsYesterday_questIsNotCompleted_resetStreakCount() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let (sut, service, presenter) = await makeSUT(lastOpenedDate: yesterday, today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(service.messages, [.getQuest])
    }
    
    @MainActor
    private func makeSUT(
        lastOpenedDate: Date, 
        today: Date,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (StreakCountViewAdapter, QuestServiceStub, StreakCountViewPresenter) {
        let serviceStub = QuestServiceStub(
            getQuestResult: .success(uniqueQuest()),
            createQuestResult:.success(()),
            addTaskResult: .success(uniqueTask()),
            toggleTaskResult:.success(()),
            deleteTaskResult: .success(())
        )
        let presenter = StreakCountViewPresenter(viewModel: StreakCountViewModel())
        let sut = StreakCountViewAdapter(
            questService: serviceStub,
            lastOpenedDate: lastOpenedDate,
            today: today,
            presenter: presenter
        )
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(presenter, file: file, line: line)
        trackForMemoryLeaks(serviceStub, file: file, line: line)
        
        return (sut, serviceStub, presenter)
    }
}
