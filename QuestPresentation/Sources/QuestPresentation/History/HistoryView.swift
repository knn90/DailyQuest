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
    private let limitDate: Date
    @EnvironmentObject private var coordinator: HistoryCoordinator
    
    init(delegate: HistoryViewDelegate, date: Date, viewModel: HistoryViewModel) {
        self.delegate = delegate
        self._date = State(wrappedValue: date)
        self._viewModel = State(wrappedValue: viewModel)
        self.limitDate = date
    }
    
    var body: some View {
        VStack {
            datePicker
            taskList
        }
        .navigationTitle("History")
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(action: {
                    coordinator.navigateToSettings()
                }) {
                    Image(systemName: "gear")
                        .imageScale(.large)
                }
                
                Button(action: {
                    coordinator.navigateToChart()
                }) {
                    Image(systemName: "chart.bar")
                        .imageScale(.large)
                }
            }
        }
        .task {
            await delegate.onSelectedDateChange(date)
        }
    }
    
    @ViewBuilder
    private var datePicker: some View {
        DatePicker(
            "Date",
            selection: $date,
            in: ...limitDate,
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
    HistoryView(
        delegate: PreviewHistoryViewDelegate(),
        date: Calendar.current.date(byAdding: .day, value: -1, to: Date())!,
        viewModel: HistoryViewModel()
    )
    .environmentObject(HistoryCoordinator())
}

private class PreviewHistoryViewDelegate: HistoryViewDelegate {
    func onSelectedDateChange(_ date: Date) async { }
}
