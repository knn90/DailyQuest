//
//  ChartViewModel.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import Foundation

@Observable
final class ChartViewModel {
    var quests: [PresentationQuest] = []

    func loadData(from quests: [PresentationQuest]) {
        self.quests = quests
    }
}
