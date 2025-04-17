////
////  Untitled.swift
////  QuestPresentation
////
////  Created by Đinh Trần Việt Anh on 16/4/25.
////
//
//import SwiftUI
//
//struct ChartContainerView: View {
//    @State var viewModel: ChartViewModel
//    let dependency: QuestDependencyContainer
//
//    var body: some View {
//        ChartView(viewModel: viewModel)
//            .task {
//                await loadData()
//            }
//    }
//
//    private func loadData() async {
//        let calendar = Calendar.current
//        let today = calendar.startOfDay(for: dependency.todayProvider())
//        var quests: [PresentationQuest] = []
//
//        for offset in 0..<7 {
//            if let quest = try? await dependency.questService.getQuest(by: today.addingTimeInterval(Double(-offset * 86400))) {
//                let presentationQuest = quest.toPresentationModel()
//                let normalizedQuest = PresentationQuest(
//                    id: presentationQuest.id,
//                    timestamp: calendar.startOfDay(for: presentationQuest.timestamp),
//                    tasks: presentationQuest.tasks
//                )
//                quests.append(normalizedQuest)
//            }
//        }
//
//        viewModel.loadData(from: quests)
//    }
//}
