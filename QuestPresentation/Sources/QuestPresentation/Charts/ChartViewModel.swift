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
    var quests: [PresentationQuest] = []
    
    func loadData(todayProvider: @escaping () -> Date, questService: QuestService) async {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: todayProvider())
        var quests: [PresentationQuest] = []
        
        for offset in 0..<7 {
            if let quest = try? await questService.getQuest(by: today.addingTimeInterval(Double(-offset * 86400))) {
                let presentationQuest = quest.toPresentationModel()
                let normalizedQuest = PresentationQuest(
                    id: presentationQuest.id,
                    timestamp: calendar.startOfDay(for: presentationQuest.timestamp),
                    tasks: presentationQuest.tasks
                )
                quests.append(normalizedQuest)
            }
        }
        
        self.quests = quests
    }
    
    var groupedTasks: [(date: Date, completed: Int, incomplete: Int)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let pastWeekDates = (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }
        
        let allDatedTasks: [(task: PresentationTask, date: Date)] = quests.flatMap { quest in
            quest.tasks.map { task in
                (task: task, date: calendar.startOfDay(for: quest.timestamp))
            }
        }
        
        let groupedByDate = Dictionary(grouping: allDatedTasks, by: { $0.date })
        
        return pastWeekDates.reversed().map { date in
            let tasksForDate = groupedByDate[date] ?? []
            let completed = tasksForDate.filter { $0.task.isCompleted }.count
            let incomplete = tasksForDate.filter { !$0.task.isCompleted }.count
            return (date: date, completed: completed, incomplete: incomplete)
        }
    }
    
    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd"
        return formatter.string(from: date)
    }
}
