//
//  QuestStore.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 1/6/24.
//

import Foundation
import QuestServices

public protocol QuestStore {
    func getLatestQuest() async throws -> DailyQuest?
    func getQuest(by date: Date) async throws -> DailyQuest?
    func insert(quest: DailyQuest) async throws
    func addTask(_ task: DailyTask) async throws
    func updateTask(_ task: DailyTask) async throws
    func deleteTask(_ task: DailyTask) async throws
    func fetchQuestsInRange(from startDate: Date, to endDate: Date) async throws -> [DailyQuest]?
}
