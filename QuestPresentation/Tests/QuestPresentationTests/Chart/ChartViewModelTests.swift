//
//  ChartViewModelTests.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 21/4/25.
//

import XCTest
@testable import QuestPresentation

final class ChartViewModelTests: XCTestCase {

    func test_loadData_success() async {
        let mock = MockDelegate()
        let viewModel = ChartViewModel(delegate: mock)
        let today = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!

        await viewModel.loadData(startDate: today, endDate: tomorrow)

        XCTAssertEqual(viewModel.data.count, 2)
        XCTAssertEqual(viewModel.data[0].completed, 1)
        XCTAssertEqual(viewModel.data[0].incomplete, 1)
        XCTAssertEqual(viewModel.data[1].completed, 1)
    }

    func test_loadData_error() async {
        let mock = MockDelegate()
        mock.shouldFail = true
        let viewModel = ChartViewModel(delegate: mock)
        let today = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!

        await viewModel.loadData(startDate: today, endDate: tomorrow)

        XCTAssertTrue(viewModel.isShowingError)
        XCTAssertTrue(viewModel.data.isEmpty)
    }
}
