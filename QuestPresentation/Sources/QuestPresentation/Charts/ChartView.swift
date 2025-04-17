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
    let todayProvider: () -> Date
    let questService: QuestService
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Task Completion Summary")
                .font(.title2)
                .padding(.leading)
            
            Chart {
                ForEach(viewModel.groupedTasks, id: \.date) { data in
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
        .task {
            await viewModel.loadData(todayProvider: todayProvider, questService: questService)
        }
    }
}
