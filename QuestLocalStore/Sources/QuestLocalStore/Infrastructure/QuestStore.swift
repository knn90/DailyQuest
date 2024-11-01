//
//  QuestStore.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 1/6/24.
//

import Foundation
import QuestServices

public protocol QuestStore {
    func retrieve(date: Date) throws -> DailyQuest?
    func insert(quest: DailyQuest) throws
    func update(quest: DailyQuest) throws
    func addTask(_ task: DailyTask, to date: Date) throws
    func reset(quest: DailyQuest) throws -> DailyQuest
}
