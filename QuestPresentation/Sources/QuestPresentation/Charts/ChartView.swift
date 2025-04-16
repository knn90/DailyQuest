//
//  ChartView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import SwiftUI
import Charts

struct ChartView: View {
    let quests: [PresentationQuest]

    var body: some View {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let pastWeekDates = (0..<7).map { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)!
        }

        let allDatedTasks: [(task: PresentationTask, date: Date)] = quests.flatMap { quest in
            quest.tasks.map { task in
                (task: task, date: calendar.startOfDay(for: quest.timestamp))
            }
        }

        let groupedByDate = Dictionary(grouping: allDatedTasks, by: { $0.date })

        VStack(alignment: .leading) {
            Text("Task Completion Summary")
                .font(.title2)
                .padding(.leading)

            Chart {
                ForEach(pastWeekDates.reversed(), id: \.self) { date in
                    let tasksForDate = groupedByDate[date] ?? []
                    let completedCount = Double(tasksForDate.filter { $0.task.isCompleted }.count)
                    let incompleteCount = Double(tasksForDate.filter { !$0.task.isCompleted }.count)

                    if completedCount > 0 {
                        BarMark(
                            x: .value("Date", formattedDate(date)),
                            y: .value("Completed", completedCount)
                        )
                        .foregroundStyle(.green)
                    }

                    if incompleteCount > 0 {
                        BarMark(
                            x: .value("Date", formattedDate(date)),
                            y: .value("Incomplete", incompleteCount)
                        )
                        .foregroundStyle(.gray)
                    }

                    if completedCount == 0 && incompleteCount == 0 {
                        BarMark(
                            x: .value("Date", formattedDate(date)),
                            y: .value("Empty", 0.1)
                        )
                        .opacity(0)
                    }
                }
            }
            .frame(height: 300)
            .padding()
        }
    }

    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd"
        return formatter.string(from: date)
    }
}
