//
//  HistoryView.swift
//  QuestPresentation
//
//  Created by Khoi Nguyen on 28/11/24.
//

import SwiftUI
    
protocol HistoryViewDelegate {
    func onSelectedDateChange(_ date: Date)
}

struct HistoryView: View {
    private let delegate: HistoryViewDelegate
    @State private var viewModel: HistoryViewModel
    
    init(delegate: HistoryViewDelegate, viewModel: HistoryViewModel) {
        self.delegate = delegate
        self._viewModel = State(wrappedValue: viewModel)
    }
    
    var body: some View {
        VStack {
            datePicker
            taskList
        }
        .navigationTitle("History")
    }
    
    @ViewBuilder
    private var datePicker: some View {
        DatePicker(
            "Start Date",
            selection: $viewModel.date,
            displayedComponents: [.date]
        )
        .datePickerStyle(.compact)
        .padding(.horizontal)
        .onChange(of: viewModel.date) { _, newValue in
            delegate.onSelectedDateChange(newValue)
        }
    }
    
    @ViewBuilder
    private var taskList: some View {
        List {
            ForEach(viewModel.tasks) { task in
                NonEditTaskView(task: task)
                    .listRowBackground(Color(.clear))
                    .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }
}

#Preview {
    HistoryView(delegate: HistoryViewAdapter(), viewModel: HistoryViewModel())
}
