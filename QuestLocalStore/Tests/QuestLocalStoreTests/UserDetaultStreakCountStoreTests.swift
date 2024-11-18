//
//  UserDetaultStreakCountStoreTests.swift
//
//
//  Created by Khoi Nguyen on 17/11/24.
//

import Foundation
import XCTest

@testable import QuestLocalStore

final class UserDetaultStreakCountStoreTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        cleanupTestDataArtifact()
    }
    
    override func tearDown() {
        super.tearDown()
        cleanupTestDataArtifact()
    }
    
    func test_getStreakCount_returnsOneWhenEmptyStreak() async throws {
        let (sut, _) = makeSUT()
        
        let receivedStreak = sut.getStreakCount()
        
        XCTAssertEqual(receivedStreak, 1)
    }
    
    func test_getStreakCount_returnsSavedCountWhenNonEmptyStreak() async throws {
        let (sut, userDefault) = makeSUT()
        
        userDefault.setValue(2, forKey: sut.streakCountKey)
        let receivedStreak = sut.getStreakCount()
        XCTAssertEqual(receivedStreak, 2)
        
        userDefault.setValue(5, forKey: sut.streakCountKey)
        let updateStreak = sut.getStreakCount()
        XCTAssertEqual(updateStreak, 5)
    }
    
    func test_resetStreakCount_returnsOne() async throws {
        let (sut, userDefault) = makeSUT()
        
        let receivedStreak = sut.resetStreakCount()
        XCTAssertEqual(receivedStreak, 1)
        
        userDefault.setValue(5, forKey: sut.streakCountKey)
        let updateStreak = sut.resetStreakCount()
        XCTAssertEqual(updateStreak, 1)
    }
    
    func test_increaseStreakCount_returnOneOnEmptyStreak() async throws {
        let (sut, _) = makeSUT()
        
        let receivedStreak = sut.increaseStreakCount()
        XCTAssertEqual(receivedStreak, 1)
    }
    
    func test_increaseStreakCount_increaseStreakCountByOneAndReturn() async throws {
        let (sut, userDefault) = makeSUT()
        
        userDefault.setValue(5, forKey: sut.streakCountKey)
        var updateStreak = sut.increaseStreakCount()
        XCTAssertEqual(updateStreak, 6)
        
        userDefault.setValue(14, forKey: sut.streakCountKey)
        updateStreak = sut.increaseStreakCount()
        XCTAssertEqual(updateStreak, 15)
    }
    
    private func makeSUT(
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (UserDetaultStreakCountStore, UserDefaults) {
        let userDefault = UserDefaults(suiteName: #file)!
        let sut = UserDetaultStreakCountStore(userDefault: userDefault)
        
        trackForMemoryLeaks(userDefault, file: file, line: line)
        trackForMemoryLeaks(sut, file: file, line: line)
        
        return (sut, userDefault)
    }
    
    private func cleanupTestDataArtifact() {
        let userDefault = UserDefaults(suiteName: #file)
        userDefault?.removePersistentDomain(forName: #file)
    }
}
 
