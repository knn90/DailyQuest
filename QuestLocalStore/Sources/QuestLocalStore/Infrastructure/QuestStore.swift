//
//  QuestStore.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 1/6/24.
//

import Foundation
import QuestServices

public protocol QuestStore {
    func retrieve(date: Date) async throws -> DailyQuest?
    func insert(quest: DailyQuest) async throws
    func addTask(_ task: DailyTask, to date: Date) async throws
    func updateTask(_ task: DailyTask, for date: Date) async throws
    func deleteTask(_ task: DailyTask, from date: Date) async throws
}
