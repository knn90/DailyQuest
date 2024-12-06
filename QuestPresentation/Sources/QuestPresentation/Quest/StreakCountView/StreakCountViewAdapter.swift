//
//  StreakCountViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import Foundation
import QuestServices

final class StreakCountViewAdapter: StreakCountViewDelegate {
    private let questService: QuestService
    private let streakCountService: StreakCountService
    private let todayProvider: () -> Date
    private let presenter: StreakCountViewPresenter
    
    init(questService: QuestService, streakCountService: StreakCountService, todayProvider: @escaping () -> Date, presenter: StreakCountViewPresenter) {
        self.questService = questService
        self.streakCountService = streakCountService
        self.presenter = presenter
        self.todayProvider = todayProvider
    }
    
    func getStreakCount() async {
        do {
            guard let quest = try await questService.getLatestQuest() else {
                await resetStreakCount()
                return
            }
            let today = todayProvider()
            if quest.timestamp.isSameDay(with: today) {
                let count = streakCountService.getStreakCount()
                await presenter.updateStreakCount(count)
            } else if quest.timestamp.isYesterday(of: today) {
                if quest.isCompleted {
                    let streakCount = streakCountService.increaseStreakCount()
                    await presenter.updateStreakCount(streakCount)
                } else {
                    await resetStreakCount()
                }
            } else {
                await resetStreakCount()
            }
        } catch {
            
        }
    }
    
    private func resetStreakCount() async {
        let count = streakCountService.resetStreakCount()
        await presenter.updateStreakCount(count)
    }
}
