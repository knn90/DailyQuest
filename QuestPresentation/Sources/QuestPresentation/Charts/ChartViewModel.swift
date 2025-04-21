//
//  ChartViewModel.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import Foundation

protocol ChartViewModelDelegate {
    func getAllQuests(from startDate: Date, to endDate: Date) async throws -> [PresentationQuest]
}

final class ChartViewModel: ObservableObject {
    @Published var data: [BarChartItem] = []
    @Published var isLoading = false
    @Published var isShowingError = false

    private let delegate: ChartViewModelDelegate

    init(delegate: ChartViewModelDelegate) {
        self.delegate = delegate
    }

    func loadData(dateRange: [Date]) async {
        guard let start = dateRange.first, let end = dateRange.last else { return }
        isLoading = true
        do {
            let quests = try await delegate.getAllQuests(from: start, to: end)
            data = groupTasks(quests: quests, dateRange: dateRange)
        } catch {
            isShowingError = true
        }
        isLoading = false
    }

    func groupedTasks(in range: [Date]) -> [BarChartItem] {
        return data
    }

    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd"
        return formatter.string(from: date)
    }

    private func groupTasks(quests: [PresentationQuest], dateRange: [Date]) -> [BarChartItem] {
        var grouped: [BarChartItem] = []
        for date in dateRange {
            let quest = quests.first(where: { $0.timestamp.isSameDay(with: date) })
            let completed = quest?.tasks.filter { $0.isCompleted }.count ?? 0
            let incomplete = quest?.tasks.filter { !$0.isCompleted }.count ?? 0
            grouped.append(BarChartItem(date: date, completed: completed, incomplete: incomplete))
        }
        return grouped
    }
}

struct BarChartItem {
    let date: Date
    let completed: Int
    let incomplete: Int
}
