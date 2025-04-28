//
//  ChartViewAdapter.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 18/4/25.
//

import Foundation
import QuestServices

final class ChartViewAdapter: ChartViewModelDelegate {
    let questService: QuestService

    init(questService: QuestService) {
        self.questService = questService
    }

    func fetchQuestsInRange(from startDate: Date, to endDate: Date) async throws -> [PresentationQuest] {
        let quests = try await questService.fetchQuestsInRange(from: startDate, to: endDate) ?? []
        return quests.map { $0.toPresentationModel() }
    }
}
