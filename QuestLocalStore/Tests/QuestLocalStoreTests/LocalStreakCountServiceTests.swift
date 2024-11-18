//
//  LocalStreakCountServiceTests.swift
//
//
//  Created by Khoi Nguyen on 17/11/24.
//

import Foundation
import XCTest

@testable import QuestLocalStore

final class LocalStreakCountServiceTests: XCTestCase {
    func test_getStreakCount_sendGetStreakCountToStore() async throws {
        let (sut, store) = makeSUT(stubStreakCount: 23)
        
        let receivedStreak = sut.getStreakCount()
        
        XCTAssertEqual(store.messages, [.getStreakCount])
        XCTAssertEqual(receivedStreak, 23)
    }
    
    func test_resetStreakCount_sendResetStreakCountToStore() async throws {
        let (sut, store) = makeSUT()
        
        let receivedStreak = sut.resetStreakCount()
        
        XCTAssertEqual(store.messages, [.resetStreakCount])
        XCTAssertEqual(receivedStreak, 1)
    }
    
    func test_increaseStreakCount_sendIncreaseStreakCountToStore() async throws {
        let (sut, store) = makeSUT(stubStreakCount: 45)
        
        let receivedStreak = sut.increaseStreakCount()
        
        XCTAssertEqual(store.messages, [.increaseStreakCount])
        XCTAssertEqual(receivedStreak, 45)
    }
    
    private func makeSUT(
        stubStreakCount: Int = 0,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (LocalStreakCountService, StreakCountStoreSpy) {
        let store = StreakCountStoreSpy(stubStreakCount: stubStreakCount)
        let sut = LocalStreakCountService(store: store)
        
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(sut, file: file, line: line)
        
        return (sut, store)
    }
    
}

private final class StreakCountStoreSpy: StreakCountStore {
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
