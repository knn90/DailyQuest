//
//  QuestRepository.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 10/5/24.
//

import Foundation
import SwiftData
import QuestServices

@ModelActor
public actor ModelActorDatabase {
    
    public init(container: ModelContainer) {
        self.modelContainer = container
        let context = ModelContext(container)
        context.autosaveEnabled = true
        modelExecutor = DefaultSerialModelExecutor(modelContext: context)
    }
    
    public func delete(_ model: some PersistentModel) {
        self.modelContext.delete(model)
    }
    
    public func insert(_ model: some PersistentModel) {
        self.modelContext.insert(model)
    }
    
    public func delete<T: PersistentModel>(
        where predicate: Predicate<T>?
    ) async throws {
        try self.modelContext.delete(model: T.self, where: predicate)
    }
    
    public func save() throws {
        guard modelContext.hasChanges else { return }
        try self.modelContext.save()
    }
    
    public func fetch<T>(_ descriptor: FetchDescriptor<T>) throws -> [T] where T: PersistentModel {
        return try self.modelContext.fetch(descriptor)
    }
}

public final class SwiftDataQuestStore: QuestStore {
    private let persistenceActor: ModelActorDatabase
    enum Error: Swift.Error {
        case questNotFound
        case taskNotFound
    }
    
    public init(inMemoryOnly: Bool = false) throws {
        let schema = Schema([LocalDailyQuest.self, LocalDailyTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemoryOnly)
        let container = try ModelContainer(for: schema, configurations: config)
        self.persistenceActor = ModelActorDatabase(modelContainer: container)
    }
    
    public func getLatestQuest() async throws -> DailyQuest? {
        let localQuest = try await persistenceActor.fetch(LocalDailyQuest.fetchLatest())
        
        return localQuest.first?.toModel()
    }
    
    public func getQuest(by date: Date) async throws -> DailyQuest? {
        let localQuest = try await persistenceActor.fetch(
            LocalDailyQuest.fetch(by: date))
        
        return localQuest.first?.toModel()
    }
    
    public func insert(quest: DailyQuest) async throws {
        let localTasks = quest.tasks.toLocals()
        let localQuest = LocalDailyQuest(questId: quest.id, timestamp: quest.timestamp, tasks: localTasks)
        await persistenceActor.insert(localQuest)
    }
    
    public func addTask(_ task: DailyTask) async throws {
        guard let quest = try await persistenceActor.fetch(LocalDailyQuest.fetchLatest()).first else {
            throw Error.questNotFound
        }
        let localTask = task.toLocal()
        // Insert first, assign later
        // https://stackoverflow.com/questions/77498274/swiftdata-exc-breakpoint-when-setting-relationship
        await persistenceActor.insert(localTask)
        localTask.quest = quest
        quest.tasks?.append(localTask)
    }
    
    public func updateTask(_ task: DailyTask) async throws {
        guard let quest = try await persistenceActor.fetch(LocalDailyQuest.fetchLatest()).first else {
            throw Error.questNotFound
        }
        
        guard let localTask = quest.tasks?.first(where: { $0.taskId == task.id}) else {
            throw Error.taskNotFound
        }
        
        localTask.title = task.title
        localTask.taskDescription = task.description
        localTask.isCompleted = task.isCompleted
    }
    
    public func deleteTask(_ task: DailyTask) async throws {
        guard let quest = try await persistenceActor.fetch(LocalDailyQuest.fetchLatest()).first else {
            throw Error.questNotFound
        }
        
        guard let deletingIndex = quest.tasks?.firstIndex(where: { $0.taskId == task.id}) else {
            throw Error.taskNotFound
        }
        
        quest.tasks?.remove(at: deletingIndex)
    }
    
    public func getAllQuests(from startDate: Date, to endDate: Date) async throws -> [DailyQuest]? {
        let localQuests = try await persistenceActor.fetch(LocalDailyQuest.fetch(from: startDate, to: endDate))
        return localQuests.map { $0.toModel() }
    }
}

// Internal Extension for Unit test
extension SwiftDataQuestStore {
    func retrieveAllQuest() async throws -> [LocalDailyQuest] {
        return try await persistenceActor
            .fetch(LocalDailyQuest.fetchAll())
    }
    
    func retrieveAllTask() async throws -> [LocalDailyTask] {
        return try await persistenceActor
            .fetch(LocalDailyTask.fetchAll())
    }
}

private extension DailyQuest {
    func toLocal() -> LocalDailyQuest {
        LocalDailyQuest(questId: id, timestamp: timestamp, tasks: tasks.toLocals())
    }
}

private extension DailyTask {
    func toLocal() -> LocalDailyTask {
        LocalDailyTask(taskId: id, title: title, taskDescription: description, isCompleted: isCompleted)
    }
}

private extension Array where Element == DailyTask {
    func toLocals() -> [LocalDailyTask] {
        map { $0.toLocal() }
    }
}

private extension LocalDailyQuest {
    func toModel() -> DailyQuest {
        DailyQuest(id: questId, timestamp: timestamp, tasks: tasks?.toModels() ?? [])
    }
}

private extension LocalDailyTask {
    func toModel() -> DailyTask {
        DailyTask(id: taskId, title: title, description: taskDescription, isCompleted: isCompleted,timestamp: Date())
    }
}

private extension Array where Element == LocalDailyTask {
    func toModels() -> [DailyTask] {
        map { $0.toModel() }
    }
}
