//
//  DailyQuestApp.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI
import QuestLocalStore
import QuestPresentation
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()
    return true
  }
}

@main
struct DailyQuestApp: App {
    private let store = try! SwiftDataQuestStore()
    private let todayProvider = { Date().startOfDay }
    private let lastOpenedDateProvider = { LastOpenedDate.get() }
    
    @Environment(\.scenePhase) private var scenePhase
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    init() {
        NotificationService.shared.registerNotificationPermission()
        NotificationService.shared.setupNotification()   
    }
    
    var body: some Scene {
        WindowGroup {
            let questService = LocalQuestService(store: store)
            let streakCountService = LocalStreakCountService(
                store: UserDetaultStreakCountStore(userDefault: UserDefaults.standard))
            let dependencyContainer = QuestDependencyContainer(
                questService: questService,
                streakCountService: streakCountService,
                lastOpenedDate: lastOpenedDateProvider,
                todayProvider: todayProvider)
            QuestCoordinatorView(dependency: dependencyContainer)
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    if newPhase == .active {
                        LastOpenedDate.set(todayProvider())
                    }
                }
        }
    }
}

extension Date {
    var startOfDay: Date {
        return Calendar.current.startOfDay(for: self)
    }
    
    func add(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self)!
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
