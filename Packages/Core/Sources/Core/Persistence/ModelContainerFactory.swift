import Foundation
import SwiftData

// MARK: - Schema migration convention (pre-release)
//
// The app is unreleased → no on-device data to preserve, so we migrate the SwiftData
// schema DIRECTLY instead of maintaining a VersionedSchema / SchemaMigrationPlan:
//
//  • Additive optional fields (e.g. `pausedUntil: Date?`, anchor `UUID?`): just add the
//    property to the @Model. SwiftData does automatic lightweight migration — no plan needed.
//  • Incompatible changes (new non-optional field, type change, `.unique` on a column with
//    duplicates): container init throws. In dev, wipe the store — delete the app from the
//    simulator or remove the `.store` file. No users → safe.
//
// BEFORE FIRST APP STORE SUBMISSION: add a VersionedSchema (SchemaV1) + SchemaMigrationPlan
// baseline here. After release, on-device data must survive upgrades and direct migration is
// no longer safe. See issue #104 / .claude/reports/research-260714-1438-104.md.

public enum ModelContainerFactory {
    public static let schema = Schema([
        LocalChecklistItem.self,
        LocalChecklistItemCompletion.self,
    ])

    public static func make(inMemory: Bool = false) throws -> ModelContainer {
        // On-disk stores live in the App Group container so out-of-process surfaces (widgets,
        // extensions) read the same data. In-memory stores (tests, previews) stay process-local —
        // they have no App Group entitlement to resolve.
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            groupContainer: inMemory ? .none : .identifier(AppGroup.identifier)
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
