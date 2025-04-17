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
