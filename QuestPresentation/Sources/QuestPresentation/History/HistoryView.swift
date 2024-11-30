//
//  HistoryView.swift
//  QuestPresentation
//
//  Created by Khoi Nguyen on 28/11/24.
//

import SwiftUI
    
struct HistoryView: View {
    @State private var date = Date()
    @State private var shouldShowCalendar = false
    @State private var tasks = [PresentationTask(id: "1", title: "title abc", description: "description", isCompleted: false)]
    
    var body: some View {
        VStack {
            datePicker
            List {
                ForEach(tasks) { task in
                    Text(task.title)
//                    TaskView(task: task, viewModel: viewModel)
                    .contentShape(.rect) // Make tap area bigger
//                    .onTapGesture {
//                        coordinator.path.append(task.wrappedValue)
//                    }
                    .listRowBackground(Color(.clear))
                    .listRowSeparator(.hidden)
                }
            }.task {
//                await viewModel.getDailyQuest()
            }
            
            
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        
        }
        .navigationTitle("History")
        .padding()
        
    }
    
    @ViewBuilder
    private var datePicker: some View {
        DatePicker(
            "Start Date",
            selection: $date,
            displayedComponents: [.date]
        )
        .datePickerStyle(.automatic)
        .padding()
    }
}

#Preview {
    HistoryView()
}
