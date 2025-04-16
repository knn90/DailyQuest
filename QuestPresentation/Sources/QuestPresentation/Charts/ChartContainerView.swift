//
//  Untitled.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import SwiftUI
import QuestServices

struct ChartContainerView: View {
    let dependency: QuestDependencyContainer
    @State private var quests: [PresentationQuest] = []

    var body: some View {
        ChartView(quests: quests)
            .task {
                if let quest = try? await dependency.questService.getQuest(by: dependency.todayProvider()) {
                    quests = [quest.toPresentationModel()]
                }
            }
    }
}
