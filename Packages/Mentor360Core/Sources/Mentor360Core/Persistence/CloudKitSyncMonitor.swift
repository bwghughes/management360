import CloudKit
import Foundation
import Observation

/// Tracks iCloud / CloudKit availability cleanly without crashing when running
/// in local-only fallback mode (e.g., unsigned simulator builds).
@MainActor
@Observable
public final class CloudKitSyncMonitor {
    public enum Status: Sendable, Equatable {
        case checking
        case syncingPrivateCloudKit
        case noICloudAccount
        case restricted
        case temporarilyUnavailable
        case localOnlyFallback(reason: String)
        case error(String)

        public var title: String {
            switch self {
            case .checking: "Checking iCloud..."
            case .syncingPrivateCloudKit: "iCloud Sync Active"
            case .noICloudAccount: "iCloud Signed Out"
            case .restricted: "iCloud Restricted"
            case .temporarilyUnavailable: "iCloud Temporarily Unavailable"
            case .localOnlyFallback: "Local Storage Only"
            case .error: "iCloud Status Error"
            }
        }

        public var detail: String {
            switch self {
            case .checking:
                return "Verifying your private CloudKit container."
            case .syncingPrivateCloudKit:
                return "Partner records sync automatically across your iPhone, Mac, and Apple TV."
            case .noICloudAccount:
                return "Sign in to iCloud in System Settings to sync Mentor 360 across your Apple devices. Changes stay safely saved locally."
            case .restricted:
                return "iCloud access is restricted on this device. Changes are saved locally."
            case .temporarilyUnavailable:
                return "iCloud is temporarily unavailable. Changes will sync automatically once connectivity returns."
            case .localOnlyFallback(let reason):
                return "CloudKit container unavailable (\(reason)). Running in offline local mode."
            case .error(let message):
                return message
            }
        }

        public var systemImage: String {
            switch self {
            case .checking: "icloud"
            case .syncingPrivateCloudKit: "checkmark.icloud.fill"
            case .noICloudAccount, .restricted, .temporarilyUnavailable: "icloud.slash"
            case .localOnlyFallback: "externaldrive.fill"
            case .error: "exclamationmark.icloud.fill"
            }
        }
    }

    public private(set) var status: Status
    public let containerIdentifier: String
    public let activeSyncMode: ModelContainerFactory.SyncMode
    public private(set) var lastCheckedAt: Date?

    public init(bootstrapResult: ModelContainerFactory.BootstrapResult) {
        self.activeSyncMode = bootstrapResult.activeMode
        switch bootstrapResult.activeMode {
        case .cloudKitPrivate(let identifier):
            self.containerIdentifier = identifier
            self.status = .checking
        case .localOnly, .inMemory:
            self.containerIdentifier = ModelContainerFactory.cloudKitContainerIdentifier
            self.status = .localOnlyFallback(reason: bootstrapResult.fallbackReason ?? "CloudKit disabled")
        }
    }

    public func refreshStatus() async {
        guard case .cloudKitPrivate(let identifier) = activeSyncMode else {
            lastCheckedAt = Date()
            return
        }

        status = .checking
        do {
            let accountStatus = try await CKContainer(identifier: identifier).accountStatus()
            switch accountStatus {
            case .available:
                status = .syncingPrivateCloudKit
            case .noAccount:
                status = .noICloudAccount
            case .restricted:
                status = .restricted
            case .temporarilyUnavailable:
                status = .temporarilyUnavailable
            case .couldNotDetermine:
                status = .error("Could not determine iCloud account status.")
            @unknown default:
                status = .error("Unknown iCloud account status.")
            }
        } catch {
            status = .error(error.localizedDescription)
        }
        lastCheckedAt = Date()
    }
}
