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
    private let lastOpenedDate: () -> Date
    private let today: () -> Date
    private let presenter: StreakCountViewPresenter
    
    init(questService: QuestService, streakCountService: StreakCountService, lastOpenedDate: @escaping () -> Date, today: @escaping () -> Date, presenter: StreakCountViewPresenter) {
        self.questService = questService
        self.streakCountService = streakCountService
        self.presenter = presenter
        self.lastOpenedDate = lastOpenedDate
        self.today = today
    }
    
    func getStreakCount() async {
        let lastOpenedDate = lastOpenedDate()
        let today = today()
        guard lastOpenedDate != today else {
            let count = streakCountService.getStreakCount()
            await presenter.updateStreakCount(count)
            return
        }
        
        if lastOpenedDate.isYesterday(of: today) {
            do {
                guard let quest = try await questService.getQuest(date: lastOpenedDate) else {
                    await resetStreakCount()
                    return
                }
                
                if quest.isCompleted {
                    let streakCount = streakCountService.increaseStreakCount()
                    await presenter.updateStreakCount(streakCount)
                } else {
                    await resetStreakCount()
                }
            } catch {
                
            }
        } else {
            await resetStreakCount()
        }
    }
    
    private func resetStreakCount() async {
        let count = streakCountService.resetStreakCount()
        await presenter.updateStreakCount(count)
    }
}
