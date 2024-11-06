//
//  LocalTaskServiceTests.swift
//
//
//  Created by Khoi Nguyen on 2/7/24.
//

import Foundation
import XCTest
import QuestServices

@testable import QuestLocalStore

final class LocalTaskServiceTests: XCTestCase {
    func test_updateTask_sendsRequestToStore() async throws {
        let task = uniqueTask()
        let (sut, store) = makeSUT(stubResult: .success(()))

        try await sut.updateTask(task)

        XCTAssertEqual(store.messages, [.update(task)])
    }

    func test_updateTask_throwsErrorWhenStoreUpdatesFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        await XCTAssertThrowsErrorAsync(try await sut.updateTask(uniqueTask()), stubError)
    }
    
    func test_deleteTask_sendsRequestToStore() async throws {
        let task = uniqueTask()
        let (sut, store) = makeSUT(stubResult: .success(()))

        try await sut.deleteTask(task)

        XCTAssertEqual(store.messages, [.delete(task)])
    }

    func test_deleteTask_throwsErrorWhenStoreUpdatesFailed() async {
        let stubError = anyNSError()
        let (sut, _) = makeSUT(stubResult: .failure(stubError))

        await XCTAssertThrowsErrorAsync(try await sut.deleteTask(uniqueTask()), stubError)
    }

    private func makeSUT(
        stubResult: Result<Void, Error>,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (LocalTaskService, StubTaskStore) {
        let store = StubTaskStore(stubResult: stubResult)
        let sut = LocalTaskService(store: store)

        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(store, file: file, line: line)

        return (sut, store)
    }
}

private class StubTaskStore: TaskStore {

    private(set) var stubResult: Result<Void, Error>
    private(set) var messages: [Message] = []

    init(stubResult: Result<Void, Error>) {
        self.stubResult = stubResult
    }

    enum Message: Equatable {
        case update(DailyTask)
        case delete(DailyTask)
    }

    func updateTask(_ task: DailyTask) throws {
        messages.append(.update(task))
        try stubResult.get()
    }
    
    func deleteTask(_ task: DailyTask) async throws {
        messages.append(.delete(task))
        try stubResult.get()
    }
}
