import Mentor360Core
import PartnersFeature
import SwiftUI

/// Top-level application shell for Mentor 360 (iOS + macOS).
///
/// In v1 this mounts `PartnersRootView` cleanly. Future modules (Executive KPIs,
/// Pipeline & Deals, Follow-up Tasks, Mentors & Cohorts) slot directly into this shell
/// without modifying `PartnersFeature`.
struct RootView: View {
    let syncCoordinator: SyncCoordinator

    var body: some View {
        PartnersRootView(syncCoordinator: syncCoordinator)
    }
}
