//
//  ChartView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import SwiftUI
import Charts
import QuestServices

struct ChartView: View {
    @Bindable var viewModel: ChartViewModel
    let questService: QuestService

    private let maxSelectableDate = Calendar.current.date(byAdding: .day, value: -1, to: Date())!

    @State private var startDate: Date = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.date(byAdding: .day, value: -1, to: Date())!)!
    @State private var endDate: Date = Calendar.current.date(byAdding: .day, value: -1, to: Date())!

    var dateRange: [Date] {
        let calendar = Calendar.current
        guard startDate <= endDate else { return [] }
        var dates: [Date] = []
        var currentDate = calendar.startOfDay(for: startDate)
        let finalDate = calendar.startOfDay(for: endDate)
        while currentDate <= finalDate {
            dates.append(currentDate)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        return dates
    }

    var body: some View {
        VStack(alignment: .leading) {
            Text("Task Completion Summary")
                .font(.title2)
                .padding(.leading)

            HStack {
                DatePicker("From", selection: $startDate, in: ...maxSelectableDate, displayedComponents: .date)
                DatePicker("To", selection: $endDate, in: ...maxSelectableDate, displayedComponents: .date)
            }
            .padding(.horizontal)

            Chart {
                ForEach(viewModel.groupedTasks(in: dateRange), id: \.date) { data in
                    if data.completed > 0 {
                        BarMark(
                            x: .value("Date", viewModel.formattedDate(data.date)),
                            y: .value("Completed", Double(data.completed))
                        )
                        .foregroundStyle(.green)
                    }

                    if data.incomplete > 0 {
                        BarMark(
                            x: .value("Date", viewModel.formattedDate(data.date)),
                            y: .value("Incomplete", Double(data.incomplete))
                        )
                        .foregroundStyle(.gray)
                    }

                    if data.completed == 0 && data.incomplete == 0 {
                        BarMark(
                            x: .value("Date", viewModel.formattedDate(data.date)),
                            y: .value("Empty", 0.1)
                        )
                        .opacity(0)
                    }
                }
            }
            .frame(height: 300)
            .padding()
        }
        .onChange(of: startDate) { _, _ in
            Task {
                await viewModel.loadData(dateRange: dateRange, questService: questService)
            }
        }
        .onChange(of: endDate) { _, _ in
            Task {
                await viewModel.loadData(dateRange: dateRange, questService: questService)
            }
        }
        .task {
            await viewModel.loadData(dateRange: dateRange, questService: questService)
        }
    }
}
