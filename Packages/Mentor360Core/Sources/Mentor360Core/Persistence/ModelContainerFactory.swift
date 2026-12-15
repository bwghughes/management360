import Foundation
import OSLog
import SwiftData

/// Factory for creating local SwiftData `ModelContainer` instances across iOS, macOS, tvOS, previews, and tests.
public enum ModelContainerFactory {
    private static let logger = Logger(subsystem: "com.mentor360", category: "Persistence")

    public enum StorageMode: Sendable, Equatable {
        case localDisk
        case inMemory
    }

    public static var schema: Schema {
        Schema(versionedSchema: Mentor360SchemaV1.self)
    }

    /// Creates a SwiftData `ModelContainer` configured for local persistence or in-memory testing.
    public static func makeContainer(mode: StorageMode = .localDisk) throws -> ModelContainer {
        let configuration: ModelConfiguration
        switch mode {
        case .localDisk:
            configuration = ModelConfiguration(
                "Mentor360",
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )
        case .inMemory:
            configuration = ModelConfiguration(
                "Mentor360InMemory",
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
        }

        return try ModelContainer(
            for: schema,
            migrationPlan: Mentor360MigrationPlan.self,
            configurations: [configuration]
        )
    }

    /// Bootstraps the local SwiftData container for the app, falling back to in-memory only if disk creation fails.
    public static func makeAppContainer() -> ModelContainer {
        do {
            return try makeContainer(mode: .localDisk)
        } catch {
            logger.error("Local ModelContainer initialization failed, falling back to in-memory store: \(error.localizedDescription, privacy: .public)")
            do {
                return try makeContainer(mode: .inMemory)
            } catch {
                fatalError("Unable to initialize SwiftData ModelContainer: \(error)")
            }
        }
    }

    /// Convenience helper for SwiftUI Previews and Swift Testing unit tests.
    public static func makeInMemoryContainer() throws -> ModelContainer {
        try makeContainer(mode: .inMemory)
    }
}
