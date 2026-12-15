import Mentor360Core
import PartnersFeature
import SwiftData
import SwiftUI

@main
struct Mentor360App: App {
    private let modelContainer: ModelContainer
    @State private var syncCoordinator: SyncCoordinator

    init() {
        self.modelContainer = ModelContainerFactory.makeAppContainer()
        let coordinator = SyncCoordinator()
        // Register a Django `PartnerSyncHook` on `coordinator` when ready to sync remotely.
        self._syncCoordinator = State(initialValue: coordinator)
    }

    var body: some Scene {
        WindowGroup {
            RootView(syncCoordinator: syncCoordinator)
        }
        .modelContainer(modelContainer)
        #if os(macOS)
        .defaultSize(width: 1120, height: 740)
        #endif
    }
}
