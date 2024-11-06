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
