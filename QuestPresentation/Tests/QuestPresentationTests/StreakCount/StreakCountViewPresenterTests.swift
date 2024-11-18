//
//  StreakCountViewPresenterTests.swift
//
//
//  Created by Khoi Nguyen on 17/11/24.
//

import Foundation
import XCTest

@testable import QuestPresentation

final class StreakCountViewPresenterTests: XCTestCase {
    
    @MainActor
    func test_updateStreakCount_forwardUpdateMessageToViewData() async throws {
        let viewData = StreakCountViewModel()
        let presenter = StreakCountViewPresenter(viewData: viewData)
        
        await presenter.updateStreakCount(12)
        XCTAssertEqual(viewData.streakDayCount, 12)
        
        await presenter.updateStreakCount(45)
        XCTAssertEqual(viewData.streakDayCount, 45)
    }
}

private final class StreakCountViewDataSpy: StreakCountViewData {
    
    private(set) var updatedCount: Int = -1
    
    func updateStreakCount(_ count: Int) async {
        updatedCount = count
    }
}
