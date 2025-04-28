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
        let groupedByDay = Dictionary(grouping: quests, by: { Calendar.current.startOfDay(for: $0.timestamp) })

        var items: [BarChartItem] = []
        var currentDate = Calendar.current.startOfDay(for: startDate)
        let finalDate = Calendar.current.startOfDay(for: endDate)

        while currentDate <= finalDate {
            let questsForDay = groupedByDay[currentDate] ?? []
            let allTasks = questsForDay.flatMap { $0.tasks }
            let completed = allTasks.filter { $0.isCompleted }.count
            let incomplete = allTasks.filter { !$0.isCompleted }.count

            items.append(BarChartItem(date: currentDate, completed: completed, incomplete: incomplete))

            currentDate = Calendar.current.date(byAdding: .day, value: 1, to: currentDate)!
        }
        return items
    }
}

struct BarChartItem {
    let date: Date
    let completed: Int
    let incomplete: Int
}
