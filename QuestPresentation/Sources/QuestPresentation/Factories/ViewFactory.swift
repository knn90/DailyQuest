//
//  ViewFactory.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import SwiftUI

@Observable
final class ViewFactory {
    private let dependency: QuestDependencyContainer
    private let coordinator: QuestCoordinator
    
    init(dependency: QuestDependencyContainer, coordinator: QuestCoordinator) {
        self.dependency = dependency
        self.coordinator = coordinator
    }
    
    @ViewBuilder
    func makeQuestView() -> QuestView {
        let delegate = QuestViewAdapter(questService: dependency.questService)
        let viewModel = QuestViewModel(delegate: delegate, todayProvider: dependency.todayProvider)
        QuestView(viewModel: viewModel, streakCountView: makeStreakCountView)
    }
    @ViewBuilder
    func makeSettingsView() -> SettingsView {
        SettingsView()
    }
    
    @ViewBuilder
    func makeTaskDetailsView(task: PresentationTask) -> TaskDetailsView {
        let taskDetailsViewAdapter = TaskDetailsViewAdapter(questService: dependency.questService)
        TaskDetailsView(viewModel: TaskDetailsViewModel(task: task, delegate: taskDetailsViewAdapter))
    }
    
    @ViewBuilder
    func makeStreakCountView() -> StreakCountView {
        let viewModel = StreakCountViewModel()
        let presenter = StreakCountViewPresenter(viewData: viewModel)
        let adapter = StreakCountViewAdapter(
            questService: dependency.questService,
            streakCountService: dependency.streakCountService,
            todayProvider: dependency.todayProvider,
            presenter: presenter)
        StreakCountView(delegate: adapter, viewModel: viewModel)
    }
    
    @ViewBuilder
    func makeHistoryView() -> HistoryView {
        let viewModel = HistoryViewModel()
        let presenter = HistoryViewPresenter(viewData: viewModel)
        let adapter = HistoryViewAdapter(presenter: presenter, questService: dependency.questService)
        HistoryView(delegate: adapter, date: dependency.todayProvider().add(days: -1), viewModel: viewModel, coordinator: coordinator)
    }
}
