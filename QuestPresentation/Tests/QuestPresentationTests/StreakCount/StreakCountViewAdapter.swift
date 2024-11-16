//
//  StreakCountViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import XCTest
import QuestServices
@testable import QuestPresentation

final class StreakCountViewAdapterTest: XCTestCase {
    
    func test_getStreakCount_doesNotSendMessage_lastOpenedDateIsToday() async {
        let today = fixedDate()
        let (sut, service, _, _) = await makeSUT(lastOpenedDate: today, today: today)
        
        await sut.getStreakCount()
        XCTAssertTrue(service.messages.isEmpty)
    }
    
    func test_getStreakCount_SendGetQuestMessage_lastOpenedDateNotYesterday() async {
        let today = fixedDate()
        let notYesterday = today.add(days: -2)
        let (sut, service, _, _) = await makeSUT(lastOpenedDate: notYesterday, today: today)
        
        await sut.getStreakCount()
        XCTAssertTrue(service.messages.isEmpty)
    }
    
//    func test_getStreakCount_SendGetQuestMessage_lastOpenedDateIsYesterday() async {
//        let today = fixedDate()
//        let yesterday = today.add(days: -1)
//        let (sut, questService, streakCountService, _) = await makeSUT(
//            lastOpenedDate: yesterday,
//            today: today)
//        
//        await sut.getStreakCount()
//        XCTAssertEqual(questService.messages, [.getQuest])
//        XCTAssertTrue(streakCountService.messages.isEmpty)
//    }
//    
//    func test_getStreakCount_lastOpenedDateIsYesterday_questIsNotCompleted_resetStreakCount() async {
//        let today = fixedDate()
//        let yesterday = today.add(days: -1)
//        let incompleteQuest = uniqueQuest(tasks: [uniqueTask(), uniqueTask()])
//        let (sut, questService, streakCountService, _) = await makeSUT(
//            getQuestResult: .success(incompleteQuest),
//            lastOpenedDate: yesterday,
//            today: today)
//        
//        await sut.getStreakCount()
//        
//        XCTAssertEqual(questService.messages, [.getQuest])
//        XCTAssertEqual(streakCountService.messages, [.getStreakCount])
//    }
    
    @MainActor
    private func makeSUT(
        getQuestResult: Result<DailyQuest, Error> = .success(uniqueQuest()),
        lastOpenedDate: Date,
        today: Date,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (StreakCountViewAdapter, QuestServiceStub, StreakCountServiceStub, StreakCountViewPresenter) {
        let questService = QuestServiceStub(
            getQuestResult: getQuestResult,
            createQuestResult:.success(()),
            addTaskResult: .success(uniqueTask()),
            toggleTaskResult:.success(()),
            deleteTaskResult: .success(())
        )
        let streakCountService = StreakCountServiceStub()
        let presenter = StreakCountViewPresenter(viewModel: StreakCountViewModel())
        let sut = StreakCountViewAdapter(
            questService: questService,
            streakCountService: streakCountService,
            lastOpenedDate: lastOpenedDate,
            today: today,
            presenter: presenter
        )
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(presenter, file: file, line: line)
        trackForMemoryLeaks(questService, file: file, line: line)
        trackForMemoryLeaks(streakCountService, file: file, line: line)
        
        return (sut, questService, streakCountService, presenter)
    }
}

final class StreakCountServiceStub: StreakCountService {
    enum Message: Equatable {
        case getStreakCount
    }
    
    private(set) var messages: [Message] = []
    
    func getStreakCount() async -> Int {
        messages.append(.getStreakCount)
        return 0
    }
}
