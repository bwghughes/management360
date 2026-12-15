import Foundation
import Observation
import OSLog

/// Domain mutation events emitted by `PartnerService` after local SwiftData persistence succeeds.
///
/// Plug a Django REST/GraphQL client into `SyncCoordinator` to mirror these create, update,
/// and delete events to a remote backend without changing SwiftUI views or SwiftData models.
public enum PartnerSyncEvent: Sendable, Equatable {
    case partnerCreated(id: UUID)
    case partnerUpdated(id: UUID)
    case partnerDeleted(id: UUID)

    case contactCreated(id: UUID, partnerID: UUID)
    case contactUpdated(id: UUID, partnerID: UUID)
    case contactDeleted(id: UUID, partnerID: UUID?)

    case updateCreated(id: UUID, partnerID: UUID)
    case updateUpdated(id: UUID, partnerID: UUID?)
    case updateDeleted(id: UUID, partnerID: UUID?)

    case tagUpserted(id: UUID)
    case tagDeleted(id: UUID)
}

/// Extension point for synchronizing local SwiftData mutations with a remote backend (such as Django).
public protocol PartnerSyncHook: Sendable {
    func handle(event: PartnerSyncEvent) async
}

/// Coordinates local persistence status and dispatches save/update/delete events to registered sync hooks.
@MainActor
@Observable
public final class SyncCoordinator {
    public enum Mode: Sendable, Equatable {
        case localOnly
        case remoteConnected(endpointDescription: String)

        public var title: String {
            switch self {
            case .localOnly: "Local SwiftData Store"
            case .remoteConnected: "Remote Sync Connected"
            }
        }

        public var detail: String {
            switch self {
            case .localOnly:
                return "All partner records save locally via SwiftData. Remote sync hooks are ready to connect to your Django backend."
            case .remoteConnected(let endpointDescription):
                return "Syncing local SwiftData changes with \(endpointDescription)."
            }
        }

        public var systemImage: String {
            switch self {
            case .localOnly: "internaldrive.fill"
            case .remoteConnected: "arrow.triangle.2.circlepath.circle.fill"
            }
        }
    }

    private static let logger = Logger(subsystem: "com.mentor360", category: "Sync")

    public private(set) var mode: Mode
    public private(set) var lastSavedAt: Date?
    public private(set) var emittedEventCount: Int = 0
    public private(set) var recentEvents: [PartnerSyncEvent] = []

    private var hooks: [any PartnerSyncHook] = []

    public init(mode: Mode = .localOnly, hooks: [any PartnerSyncHook] = []) {
        self.mode = mode
        self.hooks = hooks
    }

    public func registerHook(_ hook: any PartnerSyncHook, mode: Mode? = nil) {
        hooks.append(hook)
        if let mode {
            self.mode = mode
        }
    }

    /// Dispatches a persisted mutation event to all registered remote sync hooks.
    public func emit(_ event: PartnerSyncEvent) {
        lastSavedAt = Date()
        emittedEventCount += 1
        recentEvents.append(event)
        if recentEvents.count > 50 {
            recentEvents.removeFirst(recentEvents.count - 50)
        }

        guard !hooks.isEmpty else { return }
        let activeHooks = hooks
        Self.logger.debug("Dispatching sync event: \(String(describing: event), privacy: .public)")

        Task {
            for hook in activeHooks {
                await hook.handle(event: event)
            }
        }
    }
}
