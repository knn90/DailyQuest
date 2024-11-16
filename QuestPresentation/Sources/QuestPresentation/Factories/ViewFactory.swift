//
//  ViewFactory.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import SwiftUI

@MainActor
final class ViewFactory: ObservableObject {
    private let dependency: QuestDependencyContainer
    
    init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
    }
    
    @ViewBuilder
    func makeQuestView() -> QuestView {
        let delegate = QuestViewAdapter(questService: dependency.questService)
        let viewModel = QuestViewModel(delegate: delegate, lastOpenedDate: dependency.lastOpenedDate, todayProvider: dependency.todayProvider)
        QuestView(viewModel: viewModel, streakCountView: makeStreakCountView)
    }
    
    @ViewBuilder
    func makeTaskDetailsView(task: PresentationTask) -> TaskDetailsView {
        let taskDetailsViewAdapter = TaskDetailsViewAdapter(questService: dependency.questService)
        TaskDetailsView(viewModel: TaskDetailsViewModel(task: task, delegate: taskDetailsViewAdapter, todayProvider: dependency.todayProvider))
    }
    
    @ViewBuilder
    func makeStreakCountView() -> StreakCountView {
        let viewModel = StreakCountViewModel()
        let presenter = StreakCountViewPresenter(viewModel: viewModel)
        let adapter = StreakCountViewAdapter(
            questService: dependency.questService,
            streakCountService: dependency.streakCountService,
            lastOpenedDate: dependency.lastOpenedDate,
            today: dependency.todayProvider(),
            presenter: presenter)
        StreakCountView(delegate: adapter, viewModel: viewModel)
    }
}
