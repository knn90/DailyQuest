//
//  DailyQuestApp.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI
import QuestLocalStore
import QuestPresentation

@main
struct DailyQuestApp: App {
    private let store = try! SwiftDataQuestStore()
    var body: some Scene {
        WindowGroup {
            let questService = LocalQuestService(store: store)
            let taskService = LocalTaskService(store: store)
            let dependencyContainer = QuestDependencyContainer(questService: questService, taskService: taskService)
            QuestCoordinatorView(dependency: dependencyContainer)
        }
    }
}
