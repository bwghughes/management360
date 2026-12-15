import DashboardTVFeature
import Mentor360Core
import SwiftData
import SwiftUI

@main
struct Mentor360TVApp: App {
    private let modelContainer: ModelContainer
    @State private var syncCoordinator: SyncCoordinator

    init() {
        self.modelContainer = ModelContainerFactory.makeAppContainer()
        let coordinator = SyncCoordinator()
        // Register a Django `PartnerSyncHook` / pull client on `coordinator` when ready.
        self._syncCoordinator = State(initialValue: coordinator)
    }

    var body: some Scene {
        WindowGroup {
            ExecutiveDashboardView(syncCoordinator: syncCoordinator)
        }
        .modelContainer(modelContainer)
    }
}
