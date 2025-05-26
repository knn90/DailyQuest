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
import FacebookCore

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()
        ApplicationDelegate.shared.application(application, didFinishLaunchingWithOptions: launchOptions)
        return true
    }
}

@main
struct DailyQuestApp: App {
    private let store = try! SwiftDataQuestStore()
    
    @Environment(\.scenePhase) private var scenePhase
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var loginViewModel = LoginViewModel()
    
    init() {
        NotificationService.shared.registerNotificationPermission()
        NotificationService.shared.setupNotification()
    }
    
    var body: some Scene {
        WindowGroup {
            if loginViewModel.isLoggedIn {
                let questService = LocalQuestService(store: store)
                let streakCountService = LocalStreakCountService(
                    store: UserDetaultStreakCountStore(userDefault: UserDefaults.standard))
                let dependencyContainer = QuestDependencyContainer(
                    questService: questService,
                    streakCountService: streakCountService,
                    todayProvider: { Date().startOfDay })
                
                TabView {
                    QuestCoordinatorView(dependency: dependencyContainer)
                        .tabItem {
                            Label("Today", systemImage: "list.dash")
                        }
                    
                    HistoryCoordinatorView(dependency: dependencyContainer)
                        .tabItem {
                            Label("History", systemImage: "calendar.badge.clock")
                        }
                }
                .tint(Color(.primaryButtonBackground))
                .environmentObject(loginViewModel)
            } else {
                NavigationStack {
                    LoginView(viewModel: loginViewModel){
                    }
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
        
        center.requestAuthorization(options: [.alert, .badge, .sound]) { (_, _) in }
    }
    
    func setupNotification() {
        let quoteOftheDay = self.quotes.randomElement() ?? "It's time to make your day count"
        UNUserNotificationCenter.current().getPendingNotificationRequests {[notificationId, quoteOftheDay] notifications in
            if notifications.contains(where: { $0.identifier == notificationId }) {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationId])
            }
            
            var dateComponents = DateComponents()
            dateComponents.hour = 20
            dateComponents.minute = 00
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            
            let content = UNMutableNotificationContent()
            content.title = "DailyQuest"
            content.body = quoteOftheDay
            content.sound = .default
            
            let request = UNNotificationRequest(identifier: notificationId, content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request)
        }
    }
    
    private let quotes = [
        "\"Success is not the key to happiness. Happiness is the key to success. If you love what you are doing, you will be successful.\" – Albert Schweitzer",
        "\"Don't watch the clock; do what it does. Keep going.\" – Sam Levenson",
        "\"Opportunities don't happen, you create them.\" – Chris Grosser",
        "\"Hard work beats talent when talent doesn’t work hard.\" – Tim Notke",
        "\"The only way to do great work is to love what you do.\" – Steve Jobs",
        "\"Your work is going to fill a large part of your life, and the only way to be truly satisfied is to do what you believe is great work.\" – Steve Jobs",
        "\"Action is the foundational key to all success.\" – Pablo Picasso",
        "\"Don't be afraid to give up the good to go for the great.\" – John D. Rockefeller",
        "\"Success usually comes to those who are too busy to be looking for it.\" – Henry David Thoreau",
        "\"The harder the conflict, the greater the triumph.\" – George Washington",
        "\"Fall seven times and stand up eight.\" – Japanese Proverb",
        "\"Our greatest glory is not in never falling, but in rising every time we fall.\" – Confucius",
        "\"It does not matter how slowly you go as long as you do not stop.\" – Confucius",
        "\"What lies behind us and what lies before us are tiny matters compared to what lies within us.\" – Ralph Waldo Emerson",
        "\"Courage is not having the strength to go on; it is going on when you don’t have the strength.\" – Theodore Roosevelt",
        "\"You may have to fight a battle more than once to win it.\" – Margaret Thatcher",
        "\"I am not afraid of storms, for I am learning how to sail my ship.\" – Louisa May Alcott",
        "\"Do not judge me by my success, judge me by how many times I fell down and got back up again.\" – Nelson Mandela",
        "\"If you're going through hell, keep going.\" – Winston Churchill",
        "\"Tough times never last, but tough people do.\" – Robert H. Schuller",
        "\"Believe you can and you're halfway there.\" – Theodore Roosevelt",
        "\"You are never too old to set another goal or to dream a new dream.\" – C.S. Lewis",
        "\"With the new day comes new strength and new thoughts.\" – Eleanor Roosevelt",
        "\"Optimism is the faith that leads to achievement. Nothing can be done without hope and confidence.\" – Helen Keller",
        "\"You miss 100% of the shots you don’t take.\" – Wayne Gretzky",
        "\"Don't limit yourself. Many people limit themselves to what they think they can do. You can go as far as your mind lets you.\" – Mary Kay Ash",
        "\"The best way to predict your future is to create it.\" – Peter Drucker",
        "\"Whether you think you can or you think you can’t, you’re right.\" – Henry Ford",
        "\"Act as if what you do makes a difference. It does.\" – William James",
        "\"The only limit to our realization of tomorrow will be our doubts of today.\" – Franklin D. Roosevelt",
        "\"Live as if you were to die tomorrow. Learn as if you were to live forever.\" – Mahatma Gandhi",
        "\"He who is not courageous enough to take risks will accomplish nothing in life.\" – Muhammad Ali",
        "\"Success is stumbling from failure to failure with no loss of enthusiasm.\" – Winston Churchill",
        "\"Mistakes are the portals of discovery.\" – James Joyce",
        "\"Learn from yesterday, live for today, hope for tomorrow.\" – Albert Einstein",
        "\"It always seems impossible until it's done.\" – Nelson Mandela",
        "\"Great things are done by a series of small things brought together.\" – Vincent Van Gogh",
        "\"If you want to lift yourself up, lift up someone else.\" – Booker T. Washington",
        "\"In the middle of every difficulty lies opportunity.\" – Albert Einstein",
        "\"You don’t have to be great to start, but you have to start to be great.\" – Zig Ziglar",
        "\"A leader is one who knows the way, goes the way, and shows the way.\" – John C. Maxwell",
        "\"Do not follow where the path may lead. Go instead where there is no path and leave a trail.\" – Ralph Waldo Emerson",
        "\"The best way to predict the future is to invent it.\" – Alan Kay",
        "\"Innovation distinguishes between a leader and a follower.\" – Steve Jobs",
        "\"Leadership is not about being in charge. It is about taking care of those in your charge.\" – Simon Sinek",
        "\"Success is not final, failure is not fatal: It is the courage to continue that counts.\" – Winston Churchill",
        "\"The pessimist complains about the wind. The optimist expects it to change. The leader adjusts the sails.\" – John Maxwell",
        "\"Be the change that you wish to see in the world.\" – Mahatma Gandhi",
        "\"No one can make you feel inferior without your consent.\" – Eleanor Roosevelt",
        "\"What you do has far greater impact than what you say.\" – Stephen Covey",
        "\"The future belongs to those who believe in the beauty of their dreams.\" – Eleanor Roosevelt",
        "\"All our dreams can come true if we have the courage to pursue them.\" – Walt Disney",
        "\"Go confidently in the direction of your dreams. Live the life you have imagined.\" – Henry David Thoreau",
        "\"Shoot for the moon. Even if you miss, you'll land among the stars.\" – Norman Vincent Peale",
        "\"Do what you can, with what you have, where you are.\" – Theodore Roosevelt",
        "\"Dream big and dare to fail.\" – Norman Vaughan",
        "\"Start where you are. Use what you have. Do what you can.\" – Arthur Ashe",
        "\"If you can dream it, you can do it.\" – Walt Disney",
        "\"Believe in your infinite potential. Your only limitations are those you set upon yourself.\" – Roy T. Bennett",
        "\"The biggest adventure you can take is to live the life of your dreams.\" – Oprah Winfrey",
        "\"Do the thing you fear, and the death of fear is certain.\" – Ralph Waldo Emerson",
        "\"Fear is only as deep as the mind allows.\" – Japanese Proverb",
        "\"Do not be afraid to give up the good to go for the great.\" – John D. Rockefeller",
        "\"Courage is resistance to fear, mastery of fear—not absence of fear.\" – Mark Twain",
        "\"You gain strength, courage, and confidence by every experience in which you stop to look fear in the face.\" – Eleanor Roosevelt",
        "\"The only thing we have to fear is fear itself.\" – Franklin D. Roosevelt",
        "\"Fear kills more dreams than failure ever will.\" – Suzy Kassem",
        "\"Face your fears, and you'll be surprised at how small they look.\" – Unknown",
        "\"Feel the fear and do it anyway.\" – Susan Jeffers",
        "\"The brave man is not he who does not feel afraid, but he who conquers that fear.\" – Nelson Mandela",
        "\"Keep your face always toward the sunshine—and shadows will fall behind you.\" – Walt Whitman",
        "\"Happiness is not something ready-made. It comes from your own actions.\" – Dalai Lama",
        "\"Gratitude turns what we have into enough.\" – Anonymous",
        "\"A positive attitude gives you power over your circumstances instead of your circumstances having power over you.\" – Joyce Meyer",
        "\"Perpetual optimism is a force multiplier.\" – Colin Powell",
        "\"Be thankful for what you have; you'll end up having more.\" – Oprah Winfrey",
        "\"Life is 10% what happens to us and 90% how we react to it.\" – Charles R. Swindoll",
        "\"The only place where your dreams become impossible is in your own thinking.\" – Robert H. Schuller",
        "\"The happiest people don't have the best of everything, they just make the best of everything.\" – Unknown",
        "\"Every day may not be good, but there's something good in every day.\" – Alice Morse Earle",
        "\"An idea not coupled with action will never get any bigger than the brain cell it occupied.\" – Arnold Glasow",
        "\"The secret of getting ahead is getting started.\" – Mark Twain",
        "\"A year from now you may wish you had started today.\" – Karen Lamb",
        "\"Do not wait; the time will never be 'just right.' Start where you stand.\" – Napoleon Hill",
        "\"Knowing is not enough; we must apply. Willing is not enough; we must do.\" – Johann Wolfgang von Goethe",
        "\"Dream big, start small, but most of all, start.\" – Simon Sinek",
        "\"Action is the foundational key to all success.\" – Pablo Picasso",
        "\"You don’t have to see the whole staircase, just take the first step.\" – Martin Luther King Jr.",
        "\"What you do today can improve all your tomorrows.\" – Ralph Marston",
        "\"The way to get started is to quit talking and begin doing.\" – Walt Disney",
        "\"Strive not to be a success, but rather to be of value.\" – Albert Einstein",
        "\"Happiness lies in the joy of achievement and the thrill of creative effort.\" – Franklin D. Roosevelt",
        "\"Your time is limited, so don’t waste it living someone else’s life.\" – Steve Jobs",
        "\"The purpose of life is not to be happy. It is to be useful, to be honorable, to be compassionate, to have it make some difference that you have lived and lived well.\" – Ralph Waldo Emerson",
        "\"Find out who you are and do it on purpose.\" – Dolly Parton",
        "\"Life is either a daring adventure or nothing at all.\" – Helen Keller",
        "\"Only those who dare to fail greatly can ever achieve greatly.\" – Robert F. Kennedy",
        "\"Don’t count the days, make the days count.\" – Muhammad Ali",
        "\"To live is the rarest thing in the world. Most people exist, that is all.\" – Oscar Wilde",
        "\"The meaning of life is to find your gift. The purpose of life is to give it away.\" – Pablo Picasso",
    ]
    
}
