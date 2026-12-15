import Foundation
import OSLog
import SwiftData

/// Factory for creating SwiftData `ModelContainer` instances across iOS, macOS, tvOS, previews, and tests.
public enum ModelContainerFactory {
    public static let cloudKitContainerIdentifier = "iCloud.com.mentor360.app"

    private static let logger = Logger(subsystem: "com.mentor360", category: "Persistence")

    public enum SyncMode: Sendable, Equatable {
        case cloudKitPrivate(containerIdentifier: String = ModelContainerFactory.cloudKitContainerIdentifier)
        case localOnly
        case inMemory

        public var isCloudKitEnabled: Bool {
            if case .cloudKitPrivate = self { return true }
            return false
        }
    }

    public struct BootstrapResult: @unchecked Sendable {
        public let container: ModelContainer
        public let activeMode: SyncMode
        public let fallbackReason: String?

        public init(container: ModelContainer, activeMode: SyncMode, fallbackReason: String? = nil) {
            self.container = container
            self.activeMode = activeMode
            self.fallbackReason = fallbackReason
        }
    }

    public static var schema: Schema {
        Schema(versionedSchema: Mentor360SchemaV1.self)
    }

    /// Creates a `ModelContainer` configured explicitly for the requested sync mode.
    public static func makeContainer(mode: SyncMode) throws -> ModelContainer {
        let configuration: ModelConfiguration
        switch mode {
        case .cloudKitPrivate(let containerIdentifier):
            configuration = ModelConfiguration(
                "Mentor360",
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .private(containerIdentifier)
            )
        case .localOnly:
            configuration = ModelConfiguration(
                "Mentor360Local",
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

    /// Bootstraps the production app container with private CloudKit sync, falling back gracefully
    /// to local-only persistence if CloudKit entitlements or container provisioning are unavailable
    /// (for example, when first launching an unsigned simulator build).
    public static func makeAppContainer(
        containerIdentifier: String = cloudKitContainerIdentifier
    ) -> BootstrapResult {
        do {
            let container = try makeContainer(mode: .cloudKitPrivate(containerIdentifier: containerIdentifier))
            return BootstrapResult(container: container, activeMode: .cloudKitPrivate(containerIdentifier: containerIdentifier))
        } catch {
            logger.error("CloudKit ModelContainer initialization failed, falling back to local store: \(error.localizedDescription, privacy: .public)")
            do {
                let localContainer = try makeContainer(mode: .localOnly)
                return BootstrapResult(
                    container: localContainer,
                    activeMode: .localOnly,
                    fallbackReason: error.localizedDescription
                )
            } catch {
                logger.fault("Local ModelContainer fallback failed, falling back to in-memory store: \(error.localizedDescription, privacy: .public)")
                do {
                    let memoryContainer = try makeContainer(mode: .inMemory)
                    return BootstrapResult(
                        container: memoryContainer,
                        activeMode: .inMemory,
                        fallbackReason: error.localizedDescription
                    )
                } catch {
                    fatalError("Unable to initialize any SwiftData ModelContainer: \(error)")
                }
            }
        }
    }

    /// Convenience helper for SwiftUI Previews and Swift Testing unit tests.
    public static func makeInMemoryContainer() throws -> ModelContainer {
        try makeContainer(mode: .inMemory)
    }
}
