//
//  ChartViewModel.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import Foundation
import QuestServices

@Observable
final class ChartViewModel {
    private var quests: [PresentationQuest] = []
    
    func loadData(dateRange: [Date], questService: QuestService) async {
        let calendar = Calendar.current
        var fetchedQuests: [PresentationQuest] = []

        for date in dateRange {
            let startOfDay = calendar.startOfDay(for: date)
            if let quest = try? await questService.getQuest(by: startOfDay) {
                let presentationQuest = quest.toPresentationModel()
                let normalizedQuest = PresentationQuest(
                    id: presentationQuest.id,
                    timestamp: startOfDay,
                    tasks: presentationQuest.tasks
                )
                fetchedQuests.append(normalizedQuest)
            }
        }
        
        self.quests = fetchedQuests
    }

    func groupedTasks(in dateRange: [Date]) -> [(date: Date, completed: Int, incomplete: Int)] {
        let calendar = Calendar.current
        let allDatedTasks: [(task: PresentationTask, date: Date)] = quests.flatMap { quest in
            quest.tasks.map { task in
                (task: task, date: calendar.startOfDay(for: quest.timestamp))
            }
        }

        let groupedByDate = Dictionary(grouping: allDatedTasks, by: { $0.date })

        return dateRange.map { date in
            let day = calendar.startOfDay(for: date)
            let tasks = groupedByDate[day] ?? []
            let completed = tasks.filter { $0.task.isCompleted }.count
            let incomplete = tasks.filter { !$0.task.isCompleted }.count
            return (date: day, completed: completed, incomplete: incomplete)
        }
    }

    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd"
        return formatter.string(from: date)
    }
}
