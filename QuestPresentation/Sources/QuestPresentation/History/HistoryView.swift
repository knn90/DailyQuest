//
//  HistoryView.swift
//  QuestPresentation
//
//  Created by Khoi Nguyen on 28/11/24.
//

import SwiftUI

protocol HistoryViewDelegate {
    func onSelectedDateChange(_ date: Date) async
}

struct HistoryView: View {
    private let delegate: HistoryViewDelegate
    @State private var viewModel: HistoryViewModel
    @State private var date: Date
    
    init(delegate: HistoryViewDelegate, date: Date, viewModel: HistoryViewModel) {
        self.delegate = delegate
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        self._date = State(wrappedValue: yesterday)
        self._viewModel = State(wrappedValue: viewModel)
    }
    
    var body: some View {
        VStack {
            datePicker
            taskList
        }
        .navigationTitle("History")
        .task {
            await delegate.onSelectedDateChange(date)
        }
    }
    
    @ViewBuilder
    private var datePicker: some View {
        DatePicker(
            "Date",
            selection: $date,
            in: ...Calendar.current.date(byAdding: .day, value: -1, to: Date())!,
            displayedComponents: [.date]
        )
        .datePickerStyle(.compact)
        .padding(.horizontal)
        .frame(height: 52)
        .onChange(of: date) { _, newValue in
            Task {
                await delegate.onSelectedDateChange(newValue)
            }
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
        .overlay {
            if viewModel.showEmptyTask {
                ContentUnavailableView("Oops! No task found", systemImage: "exclamationmark.magnifyingglass")
            }
        }
    }
}

#Preview {
    HistoryView(delegate: PreviewHistoryViewDelegate(), date: Date(), viewModel: HistoryViewModel())
}

private class PreviewHistoryViewDelegate: HistoryViewDelegate {
    func onSelectedDateChange(_ date: Date) async {
    }
}
