import DashboardTVFeature
import Mentor360Core
import SwiftData
import SwiftUI

@main
struct Mentor360TVApp: App {
    private let bootstrapResult: ModelContainerFactory.BootstrapResult
    @State private var syncMonitor: CloudKitSyncMonitor

    init() {
        let result = ModelContainerFactory.makeAppContainer()
        self.bootstrapResult = result
        self._syncMonitor = State(initialValue: CloudKitSyncMonitor(bootstrapResult: result))
    }

    var body: some Scene {
        WindowGroup {
            ExecutiveDashboardView(syncMonitor: syncMonitor)
        }
        .modelContainer(bootstrapResult.container)
    }
}
