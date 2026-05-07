import Foundation
import SwiftData

public enum ModelContainerFactory {
    public static let schema = Schema([
        LocalHabit.self,
        LocalHabitCompletion.self,
    ])

    public static func make(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
