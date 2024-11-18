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
        let stubStreak = 32
        let (sut, questService, streakCountService, presenter) = await makeSUT(
            stubStreakCount: stubStreak,
            lastOpenedDate: today,
            today: today)
        
        await sut.getStreakCount()
        XCTAssertTrue(questService.messages.isEmpty)
        XCTAssertEqual(streakCountService.messages, [.getStreakCount])
        XCTAssertEqual(presenter.messages, [.updateStreakCount(stubStreak)])
    }
    
    func test_getStreakCount_SendGetQuestMessage_lastOpenedDateNotYesterday() async {
        let today = fixedDate()
        let notYesterday = today.add(days: -2)
        let (sut, questService, streakCountService, presenter) = await makeSUT(lastOpenedDate: notYesterday, today: today)
        
        await sut.getStreakCount()
        XCTAssertTrue(questService.messages.isEmpty)
        XCTAssertEqual(streakCountService.messages, [.resetStreakCount])
        XCTAssertEqual(presenter.messages, [.updateStreakCount(1)])
    }
    
    func test_getStreakCount_SendGetQuestMessage_lastOpenedDateIsYesterday() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let (sut, questService, _, _) = await makeSUT(
            lastOpenedDate: yesterday,
            today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(questService.messages, [.getQuest])
    }
    
    func test_getStreakCount_getQuestReturnsNil_resetStreakCount() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let (sut, questService, streakCountService, _) = await makeSUT(
            getQuestResult: .success(nil),
            lastOpenedDate: yesterday,
            today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(questService.messages, [.getQuest])
        XCTAssertEqual(streakCountService.messages, [.resetStreakCount])
    }

    func test_getStreakCount_getQuestReturnsNotCompleted_resetStreakCount() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let incompleteQuest = uniqueQuest(tasks: [uniqueTask(isCompleted: true), uniqueTask(isCompleted: false)])
        let (sut, questService, streakCountService, _) = await makeSUT(
            getQuestResult: .success(incompleteQuest),
            lastOpenedDate: yesterday,
            today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(questService.messages, [.getQuest])
        XCTAssertEqual(streakCountService.messages, [.resetStreakCount])
    }
    
    func test_getStreakCount_getQuestReturnsCompleted_increaseStreakCount() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let completedQuest = uniqueQuest(tasks: [uniqueTask(isCompleted: true), uniqueTask(isCompleted: true)])
        let (sut, questService, streakCountService, _) = await makeSUT(
            getQuestResult: .success(completedQuest),
            lastOpenedDate: yesterday,
            today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(questService.messages, [.getQuest])
        XCTAssertEqual(streakCountService.messages, [.increaseStreakCount])
    }
    
    func test_presenter_getQuestReturnsNil_sendsUpdateStreakCountToOne() async throws {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let (sut, questService, streakCountService, presenter) = await makeSUT(
            getQuestResult: .success(nil),
            lastOpenedDate: yesterday,
            today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(questService.messages, [.getQuest])
        XCTAssertEqual(streakCountService.messages, [.resetStreakCount])
        XCTAssertEqual(presenter.messages, [.updateStreakCount(1)])
    }
    
    func test_presenter_getQuestReturnsNotCompleted_sendsUpdateStreakCountToOne() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let incompleteQuest = uniqueQuest(tasks: [uniqueTask(isCompleted: true), uniqueTask(isCompleted: false)])
        let (sut, questService, streakCountService, presenter) = await makeSUT(
            getQuestResult: .success(incompleteQuest),
            lastOpenedDate: yesterday,
            today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(questService.messages, [.getQuest])
        XCTAssertEqual(streakCountService.messages, [.resetStreakCount])
        XCTAssertEqual(presenter.messages, [.updateStreakCount(1)])
    }
    
    func test_getStreakCount_getQuestReturnsCompleted_sendsUpdateStreakCountWithCorrectCount() async {
        let today = fixedDate()
        let yesterday = today.add(days: -1)
        let completedQuest = uniqueQuest(tasks: [uniqueTask(isCompleted: true), uniqueTask(isCompleted: true)])
        let stubStreakCount = 44
        let (sut, questService, streakCountService, presenter) = await makeSUT(
            getQuestResult: .success(completedQuest),
            stubStreakCount: stubStreakCount,
            lastOpenedDate: yesterday,
            today: today)
        
        await sut.getStreakCount()
        
        XCTAssertEqual(questService.messages, [.getQuest])
        XCTAssertEqual(streakCountService.messages, [.increaseStreakCount])
        XCTAssertEqual(presenter.messages, [.updateStreakCount(stubStreakCount)])
    }
    
    @MainActor private func makeSUT(
        getQuestResult: Result<DailyQuest?, Error> = .success(uniqueQuest()),
        stubStreakCount: Int = 0,
        lastOpenedDate: Date,
        today: Date,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (StreakCountViewAdapter, QuestServiceStub, StreakCountServiceStub, StreakCountViewPresenterMock) {
        let questService = QuestServiceStub(
            getQuestResult: getQuestResult,
            createQuestResult:.success(()),
            addTaskResult: .success(uniqueTask()),
            toggleTaskResult:.success(()),
            deleteTaskResult: .success(())
        )
        let streakCountService = StreakCountServiceStub(stubStreakCount: stubStreakCount)
        let presenter = StreakCountViewPresenterMock(viewData: StreakCountViewModel())
        let sut = StreakCountViewAdapter(
            questService: questService,
            streakCountService: streakCountService,
            lastOpenedDate: { lastOpenedDate },
            today: { today },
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
        case resetStreakCount
        case increaseStreakCount
    }
    
    private(set) var messages: [Message] = []
    private let stubStreakCount: Int
    
    init(stubStreakCount: Int) {
        self.stubStreakCount = stubStreakCount
    }
    
    func getStreakCount() -> Int {
        messages.append(.getStreakCount)
        return stubStreakCount
    }
    
    func resetStreakCount() -> Int {
        messages.append(.resetStreakCount)
        return 1
    }
    
    func increaseStreakCount() -> Int {
        messages.append(.increaseStreakCount)
        return stubStreakCount
    }
}

final class StreakCountViewPresenterMock: StreakCountViewPresenter {
    enum Message: Equatable {
        case updateStreakCount(Int)
    }
    
    private(set) var messages: [Message] = []
    
    override func updateStreakCount(_ count: Int) async {
        messages.append(.updateStreakCount(count))
    }
}
