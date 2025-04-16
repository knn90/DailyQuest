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
        let calendar = Calendar.current
        let today = Date()
        let startOfDayToday = calendar.startOfDay(for: today)
        let groupedByDate = Dictionary(grouping: allTasks) { task -> Date in
            return calendar.startOfDay(for: task.timestamp)
        }
        
        VStack(alignment: .leading) {
            Text("Task Completion Summary (Last Week)")
                .font(.title2)
                .padding(.leading)
            
            Chart {
                ForEach(0..<7, id: \.self) { offset in
                    let date = calendar.date(byAdding: .day, value: -offset, to: startOfDayToday)!
                    let tasksForDate = groupedByDate[date] ?? []
                    let completedCount = Double(tasksForDate.filter { $0.isCompleted }.count)
                    let incompleteCount = Double(tasksForDate.filter { !$0.isCompleted }.count)
                    
                    BarMark(
                        x: .value("Date", formattedDate(date)),
                        y: .value("Completed", completedCount)
                    )
                    .foregroundStyle(.green)
                    
                    BarMark(
                        x: .value("Date", formattedDate(date)),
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
    
    func formattedDate(_ date: Date) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MM-dd"
        return dateFormatter.string(from: date)
    }
}
