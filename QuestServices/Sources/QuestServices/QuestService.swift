//
//  QuestService.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 9/5/24.
//

import Foundation

public protocol QuestService {
    func getQuest(date: Date) async throws -> DailyQuest?
    func addQuest(quest: DailyQuest) async throws
    func addTask(title: String, to date: Date) async throws -> DailyTask
    func updateTask(_ task: DailyTask, for date: Date) async throws
    func deleteTask(_ task: DailyTask, from date: Date) async throws
}

