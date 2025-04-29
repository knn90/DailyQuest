//
//  HistoryViewAdapterTests.swift
//
//
//  Created by Khoi Nguyen on 2/12/24.
//

import Foundation
import XCTest
import QuestServices

@testable import QuestPresentation

final class HistoryViewAdapterTests: XCTestCase {
    func test_getQuestByDate_sendMessageToQuestService() async {
        let date = fixedDate()
        let (sut, _, service) = makeSUT()
        
        await sut.onSelectedDateChange(date)
        
        XCTAssertEqual(service.messages, [.getQuest(date)])
    }
    
    func test_getQuestByDate_showErrorsOnFailed() async {
        let date = fixedDate()
        let (sut ,presenter, _) = makeSUT(getQuestResult: .failure(anyNSError()))
        
        await sut.onSelectedDateChange(date)
        
        XCTAssertEqual(presenter.messages, [.showError])
    }
    
    func test_getQuestByDate_showQuestOnSuccess() async {
        let date = fixedDate()
        let quest = uniqueQuest()
        let (sut ,presenter, _) = makeSUT(getQuestResult: .success(quest))
        
        await sut.onSelectedDateChange(date)
        
        XCTAssertEqual(presenter.messages, [.showQuest(quest.toPresentationModel())])
    }
    
    func test_getQuestByDate_showEmptyQuestOnSuccessWithNil() async {
        let date = fixedDate()
        let (sut ,presenter, _) = makeSUT(getQuestResult: .success(nil))
        
        await sut.onSelectedDateChange(date)
        
        XCTAssertEqual(presenter.messages, [.showEmptyQuest])
    }
    
    private func makeSUT(
        getQuestResult: Result<DailyQuest?, Error> = .success(uniqueQuest()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (HistoryViewAdapter, HistoryPresenterSpy, QuestServiceStub) {
        let questService = QuestServiceStub(
            getQuestResult: getQuestResult,
            createQuestResult:.success(()),
            addTaskResult: .success(uniqueTask()),
            toggleTaskResult:.success(()),
            deleteTaskResult: .success(()),
            fetchQuestsInRangeResult: .success([uniqueQuest()])
        )
        let presenter = HistoryPresenterSpy()
        let sut = HistoryViewAdapter(
            presenter: presenter,
            questService: questService
        )
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(questService, file: file, line: line)
        trackForMemoryLeaks(presenter, file: file, line: line)
        return (sut, presenter, questService)
    }
}

private class HistoryPresenterSpy: HistoryPresenterProtocol {
    enum Message: Equatable {
        case showError
        case showEmptyQuest
        case showQuest(PresentationQuest)
    }
    
    private(set) var messages: [Message] = []
    
    func showErrorMessage() {
        messages.append(.showError)
    }
    
    func showQuest(_ quest: PresentationQuest) {
        messages.append(.showQuest(quest))
    }
    
    func showEmptyQuest() {
        messages.append(.showEmptyQuest)
    }
}
