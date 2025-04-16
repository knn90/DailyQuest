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
        let allTasks = quests.flatMap { $0.tasks }

        let groupedByWeekday = Dictionary(grouping: allTasks) { task -> String in
            let questTimestamp = quests.first { $0.tasks.contains(where: { $0.id == task.id }) }?.timestamp ?? Date()
            let calendar = Calendar.current
            let weekday = calendar.component(.weekday, from: questTimestamp)
            return calendar.weekdaySymbols[weekday - 1]
        }

        VStack(alignment: .leading) {
            Text("Task Completion Summary")
                .font(.title2)
                .padding(.leading)

            Chart {
                ForEach(groupedByWeekday.keys.sorted(), id: \.self) { weekday in
                    let tasksForWeekday = groupedByWeekday[weekday] ?? []
                    let completedCount = Double(tasksForWeekday.filter { $0.isCompleted }.count)
                    let incompleteCount = Double(tasksForWeekday.filter { !$0.isCompleted }.count)

                    BarMark(
                        x: .value("Weekday", weekday),
                        y: .value("Completed", completedCount)
                    )
                    .foregroundStyle(.green)

                    BarMark(
                        x: .value("Weekday", weekday),
                        y: .value("Incomplete", incompleteCount)
                    )
                    .foregroundStyle(.gray)
                }
            }
            .frame(height: 300)
            .padding()
            .chartForegroundStyleScale([
                "Completed": .green,
                "Incomplete": .gray
            ])
            .chartLegend(.visible)
        }
    }
}
