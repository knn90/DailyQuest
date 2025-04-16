//
//  ChartView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import SwiftUI
import Charts

struct TaskData: Identifiable {
    let id = UUID()
    let day: String
    let status: String
    let count: Int    
}

struct ChartView: View {
    @Environment(\.dismiss) var dismiss

    let weeklyTasks: [TaskData] = [
        .init(day: "Mon", status: "Completed", count: 3),
        .init(day: "Mon", status: "Not Completed", count: 2),
        .init(day: "Tue", status: "Completed", count: 4),
        .init(day: "Tue", status: "Not Completed", count: 1),
        .init(day: "Wed", status: "Completed", count: 2),
        .init(day: "Wed", status: "Not Completed", count: 3),
        .init(day: "Thu", status: "Completed", count: 5),
        .init(day: "Thu", status: "Not Completed", count: 0),
        .init(day: "Fri", status: "Completed", count: 1),
        .init(day: "Fri", status: "Not Completed", count: 4),
        .init(day: "Sat", status: "Completed", count: 3),
        .init(day: "Sat", status: "Not Completed", count: 1),
        .init(day: "Sun", status: "Completed", count: 2),
        .init(day: "Sun", status: "Not Completed", count: 2)
    ]

    var body: some View {
        NavigationView {
            VStack {
                Text("Weekly Task Overview")
                    .font(.title2)
                    .padding(.top)

                Chart {
                    ForEach(weeklyTasks) { task in
                        BarMark(
                            x: .value("Day", task.day),
                            y: .value("Task Count", task.count)
                        )
                        .foregroundStyle(by: .value("Status", task.status))
                    }
                }
                .chartForegroundStyleScale([
                    "Completed": .green,
                    "Not Completed": .gray
                ])
                .chartLegend(.visible)
                .frame(height: 300)
                .padding()

                Spacer()
            }
            .navigationTitle("Task Chart")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }
}
