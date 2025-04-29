//
//  QuestService.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 9/5/24.
//

import Foundation

public protocol QuestService {
    func getLatestQuest() async throws -> DailyQuest?
    func getQuest(by date: Date) async throws -> DailyQuest?
    func addQuest(quest: DailyQuest) async throws
    func addTask(title: String) async throws -> DailyTask
    func updateTask(_ task: DailyTask) async throws
    func deleteTask(_ task: DailyTask) async throws
    func fetchQuestsInRange(from startDate: Date, to endDate: Date) async throws -> [DailyQuest]?
}

