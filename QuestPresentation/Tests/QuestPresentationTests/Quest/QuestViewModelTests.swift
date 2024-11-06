//
//  QuestViewModelTests.swift
//  DailyQuestTests
//
//  Created by Khoi Nguyen on 28/4/24.
//

import Foundation
import XCTest
import Combine
@testable import QuestPresentation

final class QuestViewModelTests: XCTestCase {
    var disposeBag: Set<AnyCancellable>!

    override func setUp() {
        super.setUp()
        disposeBag = Set<AnyCancellable>()
    }

    override func tearDown() {
        disposeBag = nil
        super.tearDown()
    }
    
    @MainActor
    func test_tasks_isEmptyUponCreation() {
        let (sut, _) = makeSUT()

        XCTAssertTrue(sut.tasks.isEmpty)
    }

    @MainActor
    func test_getDailyQuest_updatesIsLoadingStateCorrectly_getDailyQuestSuccess() async {
        let (sut, _) = makeSUT()
        var captureIsLoadingState = [Bool]()
        sut.$isLoading
            .sink(receiveValue: { captureIsLoadingState.append($0)})
            .store(in: &disposeBag)

        await sut.getDailyQuest(date: fixedDate())

        XCTAssertEqual(captureIsLoadingState, [false, true, false])
    }

    @MainActor
    func test_getDailyQuest_updatesIsLoadingStateCorrectly_getDailyQuestFailed() async {
        let (sut, delegate) = makeSUT(stubResult: .failure(anyNSError()))
        var captureIsLoadingState = [Bool]()
        sut.$isLoading
            .sink(receiveValue: { captureIsLoadingState.append($0)})
            .store(in: &disposeBag)

        await sut.getDailyQuest(date: fixedDate())
        XCTAssertEqual(delegate.messages, [.getDailyTasks])
        XCTAssertEqual(captureIsLoadingState, [false, true, false])
    }
    
    @MainActor
    func test_getDailyQuest_createEmptyQuests_getDailyQuestSuccessReturnsNil() async {
        let (sut, delegate) = makeSUT(stubResult: .success(nil))

        await sut.getDailyQuest(date: fixedDate())
        
        XCTAssertEqual(delegate.messages, [.getDailyTasks, .createQuest])
        XCTAssertTrue(sut.tasks.isEmpty)
    }
    
    @MainActor
    func test_getDailyQuest_sendsCreateQuestWithSameTask_OnRetrieveWithDifferentDate() async {
        let timestamp = fixedDate()
        let aDayLater = timestamp.add(days: 1)
        let stubTasks = [uniquePresentationTask(), uniquePresentationTask(isCompleted: true), uniquePresentationTask()]
        let stubQuest = uniquePresentationQuest(timestamp: timestamp,tasks: stubTasks)
        let (sut, delegate) = makeSUT(stubResult: .success(stubQuest))
        
        await sut.getDailyQuest(date: aDayLater)
        
        XCTAssertEqual(delegate.messages, [.getDailyTasks, .createQuest])
        XCTAssertEqual(sut.tasks.map(\.title), stubTasks.map(\.title))
        XCTAssertEqual(sut.tasks.map(\.description), stubTasks.map(\.description))
        XCTAssertTrue(sut.tasks.map(\.isCompleted).allSatisfy({ $0 == false }))
    }

    @MainActor
    func test_getDailyQuest_tasksStayEmpty_getDailyQuestSuccessWithEmpty() async {
        let emptyQuest = uniquePresentationQuest(tasks: [])
        let (sut, _) = makeSUT(stubResult: .success(emptyQuest))

        await sut.getDailyQuest(date: fixedDate())

        XCTAssertTrue(sut.tasks.isEmpty)
    }

    @MainActor
    func test_getDailyQuest_returnsQuestForSameDate() async {
        let today = fixedDate()
        let stubTasks = [uniquePresentationTask(createdAt: today), uniquePresentationTask(createdAt: today, isCompleted: true), uniquePresentationTask(createdAt: today)]
        let stubQuest = uniquePresentationQuest(timestamp: today, tasks: stubTasks)
        let (sut, _) = makeSUT(stubResult: .success(stubQuest))

        await sut.getDailyQuest(date: today, today: today)

        XCTAssertEqual(sut.tasks, stubTasks)
    }
    
    @MainActor
    func test_getDailyQuest_duplicatesQuestForDifferentDate() async {
        let date = fixedDate()
        let aDayLater = date.add(days: 1)
        let stubTasks = [uniquePresentationTask(createdAt: date), uniquePresentationTask(createdAt: date, isCompleted: true), uniquePresentationTask(createdAt: date)]
        let stubQuest = uniquePresentationQuest(timestamp: date, tasks: stubTasks)
        let (sut, _) = makeSUT(stubResult: .success(stubQuest))

        await sut.getDailyQuest(date: date, today: aDayLater)

        XCTAssertEqual(sut.tasks.map(\.title), stubTasks.map(\.title))
        XCTAssertEqual(sut.tasks.map(\.description), stubTasks.map(\.description))
        XCTAssertTrue(sut.tasks.map(\.isCompleted).allSatisfy({ $0 == false}))
    }

    @MainActor
    func test_getDailyQuest_updatesIsShowingErrorToTrue_getDailyQuestFailed() async {
        let (sut, _) = makeSUT(stubResult: .failure(anyNSError()))

        XCTAssertFalse(sut.isShowingError)
        await sut.getDailyQuest(date: fixedDate())
        XCTAssertTrue(sut.isShowingError)
    }

    @MainActor
    func test_addTask_updatesIsShowingErrorToTrue_addTaskFailed() async {
        let (sut, _) = makeSUT(stubAddTaskResult: .failure(anyNSError()))

        XCTAssertFalse(sut.isShowingError)
        await sut.addTask(title: "title")
        XCTAssertTrue(sut.isShowingError)
    }

    @MainActor
    func test_addTask_appendsNewTaskToTasksArray_addTaskSuccessful() async {
        let title = "Any Title"
        let task = PresentationTask(id: "any", title: title, description: "", createdAt: Date(), isCompleted: true)
        let (sut, _) = makeSUT(stubAddTaskResult: .success(task))

        XCTAssertTrue(sut.tasks.isEmpty)
        await sut.addTask(title: title)
        XCTAssertEqual(sut.tasks, [task])
    }
    
    @MainActor
    func test_toggleTask_updatesIsShowingErrorToTrue_updateTaskFailed() async {
        let task = PresentationTask(id: "any", title: "Any Title", description: "", createdAt: Date(), isCompleted: false)
        let (sut, _) = makeSUT(stubAddTaskResult: .failure(anyNSError()))

        XCTAssertFalse(sut.isShowingError)
        await sut.toggleTask(task)
        XCTAssertTrue(sut.isShowingError)
    }
    
    @MainActor
    func test_toggleTask_sendsUpdateTaskMessageToDelegate() async {
        let task = PresentationTask(id: "any", title: "Any Title", description: "", createdAt: Date(), isCompleted: false)
        let (sut, delegate) = makeSUT()

        await sut.toggleTask(task)
        XCTAssertEqual(delegate.messages, [.toggleTask(task)])
    }
    
    @MainActor
    func test_toggleTaskTwice_sendsUpdateTaskMessageToDelegateTwice() async {
        let task = PresentationTask(id: "any", title: "Any Title", description: "", createdAt: Date(), isCompleted: false)
        let (sut, delegate) = makeSUT()

        await sut.toggleTask(task)
        await sut.toggleTask(task)
        
        XCTAssertEqual(delegate.messages, [.toggleTask(task), .toggleTask(task)])
    }
    
    @MainActor
    func test_deleteTask_sendsDeleteTaskMessageToDelegate() async {
        let task = PresentationTask(id: "any", title: "Any Title", description: "", createdAt: Date(), isCompleted: false)
        let timestamp = fixedDate()
        let (sut, delegate) = makeSUT()
        sut.tasks = [task]
        
        await sut.deleteTask(at: [0], today: timestamp)
        XCTAssertEqual(delegate.messages, [.deleteTask(task, timestamp)])
    }
    
    @MainActor
    func test_deleteTaskTwice_sendsDeleteTaskMessageToDelegateTwice() async {
        let task1 = uniquePresentationTask()
        let task2 = uniquePresentationTask()
        let timestamp = fixedDate()
        let (sut, delegate) = makeSUT()
        
        sut.tasks = [task1, task2]
        
        await sut.deleteTask(at: [1], today: timestamp)
        await sut.deleteTask(at: [0], today: timestamp)
        
        XCTAssertEqual(delegate.messages, [.deleteTask(task2, timestamp), .deleteTask(task1, timestamp)])
    }

    @MainActor
    private func makeSUT(
        stubResult: Result<PresentationQuest?, Error> = .failure(anyNSError()),
        stubAddTaskResult: Result<PresentationTask, Error> = .failure(anyNSError()),
        stubToggleTaskResult: Result<Void, Error> = .failure(anyNSError()),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (QuestViewModel, StubDelegate) {
        let delegate = StubDelegate(stubResult: stubResult, stubAddTaskResult: stubAddTaskResult, stubToggleTaskResult: stubToggleTaskResult)
        let sut = QuestViewModel(delegate: delegate)

        trackForMemoryLeaks(sut, file: file, line: line)
        trackForMemoryLeaks(delegate, file: file, line: line)

        return (sut, delegate)
    }
}

private final class StubDelegate: QuestViewModelDelegate {

    enum Message: Equatable {
        case getDailyTasks
        case createQuest
        case addTask(String)
        case toggleTask(PresentationTask)
        case deleteTask(PresentationTask, Date)
    }
    
    private(set) var stubResult: Result<PresentationQuest?, Error>
    private(set) var stubAddTaskResult: Result<PresentationTask, Error>
    private(set) var stubToggleTaskResult: Result<Void, Error>
    private(set) var messages: [Message] = []
    
    init(
        stubResult: Result<PresentationQuest?, Error>,
        stubAddTaskResult: Result<PresentationTask, Error>,
        stubToggleTaskResult: Result<Void, Error>
    ) {
        self.stubResult = stubResult
        self.stubAddTaskResult = stubAddTaskResult
        self.stubToggleTaskResult = stubToggleTaskResult
    }

    func getQuest(for date: Date) async throws -> PresentationQuest? {
        messages.append(.getDailyTasks)
        return try stubResult.get()
    }

    func createQuest(_ quest: PresentationQuest) async throws {
        messages.append(.createQuest)
    }
    
    func addTask(title: String, to date: Date) throws -> PresentationTask {
        return try stubAddTaskResult.get()

    }

    func toggleTask(_ task: PresentationTask, for date: Date) async throws {
        messages.append(.toggleTask(task))
        return try stubToggleTaskResult.get()
    }
    
    func deleteTask(_ task: PresentationTask, from date: Date) async throws {
        messages.append(.deleteTask(task, date))
    }
}
