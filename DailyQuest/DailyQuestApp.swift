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
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            let questService = LocalQuestService(store: store)
            let taskService = LocalTaskService(store: store)
            let dependencyContainer = QuestDependencyContainer(questService: questService, taskService: taskService, lastOpenedDate: LastOpenedDate.get())
            QuestCoordinatorView(dependency: dependencyContainer)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .background {
                        LastOpenedDate.set(Date().startOfDay)
                    }
                }
        }
    }
}

final class LastOpenedDate {
    private static let key = "LastOpened"
    static func get() -> Date {
        guard let date = UserDefaults.standard.value(forKey: key) as? Date else {
            print("Unable to get LastOpened date")
            return Date().startOfDay
        }
        
        return date
    }
    
    static func set(_ date: Date) {
        UserDefaults.standard.set(date, forKey: key)
    }
}

extension Date {
    var startOfDay: Date {
        return Calendar.current.startOfDay(for: self)
    }
}
