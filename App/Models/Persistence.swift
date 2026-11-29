import Foundation
import SwiftData

/// SwiftData store inside the App Group container (shared with the extensions' container, never synced anywhere).
enum Persistence {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([Rule.self])
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else if let url = AppGroup.containerURL?.appending(path: "PauseFlow.store") {
            configuration = ModelConfiguration(schema: schema, url: url)
        } else {
            // shortcut: unsigned builds have no App Group; extensions read the plan from defaults, not this store.
            configuration = ModelConfiguration(schema: schema)
        }
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
