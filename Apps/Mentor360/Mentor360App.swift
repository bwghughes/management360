import Mentor360Core
import PartnersFeature
import SwiftData
import SwiftUI

@main
struct Mentor360App: App {
    private let bootstrapResult: ModelContainerFactory.BootstrapResult
    @State private var syncMonitor: CloudKitSyncMonitor

    init() {
        let result = ModelContainerFactory.makeAppContainer()
        self.bootstrapResult = result
        self._syncMonitor = State(initialValue: CloudKitSyncMonitor(bootstrapResult: result))
    }

    var body: some Scene {
        WindowGroup {
            RootView(syncMonitor: syncMonitor)
                .task {
                    await syncMonitor.refreshStatus()
                }
        }
        .modelContainer(bootstrapResult.container)
        #if os(macOS)
        .defaultSize(width: 1120, height: 740)
        #endif
    }
}
