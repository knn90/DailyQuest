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

    func loadData(startDate: Date, endDate: Date) async {
        isLoading = true
        do {
            let quests = try await delegate.getAllQuests(from: startDate, to: endDate)
            data = groupTasks(quests: quests, startDate: startDate, endDate: endDate)
        } catch {
            isShowingError = true
        }
        isLoading = false
    }

    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd"
        return formatter.string(from: date)
    }

    private func groupTasks(quests: [PresentationQuest], startDate: Date, endDate: Date) -> [BarChartItem] {
        let filteredQuests = quests.filter {
            $0.timestamp >= Calendar.current.startOfDay(for: startDate) &&
            $0.timestamp <= Calendar.current.startOfDay(for: endDate)
        }

        let groupedByDay = Dictionary(grouping: filteredQuests, by: { Calendar.current.startOfDay(for: $0.timestamp) })

        let sortedDates = groupedByDay.keys.sorted()

        return sortedDates.map { date in
            let questsForDay = groupedByDay[date] ?? []
            let allTasks = questsForDay.flatMap { $0.tasks }

            let completed = allTasks.filter { $0.isCompleted }.count
            let incomplete = allTasks.filter { !$0.isCompleted }.count

            return BarChartItem(date: date, completed: completed, incomplete: incomplete)
        }
    }
}

struct BarChartItem {
    let date: Date
    let completed: Int
    let incomplete: Int
}
