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

    init() {
        NotificationService.shared.registerNotificationPermission()
        NotificationService.shared.setupNotification()   
    }
    
    var body: some Scene {
        WindowGroup {
            let questService = LocalQuestService(store: store)
            let dependencyContainer = QuestDependencyContainer(questService: questService, lastOpenedDate: LastOpenedDate.get())
            QuestCoordinatorView(dependency: dependencyContainer)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .background {
                        LastOpenedDate.set(Date().startOfDay)
                    }
                }
        }
    }
}

extension Date {
    var startOfDay: Date {
        return Calendar.current.startOfDay(for: self)
    }
}

final class NotificationService: Sendable {
    
    static let shared = NotificationService()
    private let notificationId = "Local Notification ID"
    init() {}
    
    func registerNotificationPermission() {
        let center = UNUserNotificationCenter.current()

        center.requestAuthorization(options: [.alert, .badge, .sound]) { (success, error) in
            if success {
                print("success")
            } else {
                print("Something wrong")
            }
        }
    }
    
    func setupNotification() {
        UNUserNotificationCenter.current().getPendingNotificationRequests {[notificationId] notifications in
            guard !notifications.contains(where: { $0.identifier == notificationId }) else {
                return
            }
            
            var dateComponents = DateComponents()
            dateComponents.hour = 20
            dateComponents.minute = 00
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            
            let content = UNMutableNotificationContent()
            content.title = "DailyQuest"
            content.body = "It's time to make your day count"
            content.sound = .default
            
            let request = UNNotificationRequest(identifier: notificationId, content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request)
        }
    }
}
