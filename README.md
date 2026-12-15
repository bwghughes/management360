# Mentor 360 (`management360`)

Multiplatform Apple application (**iOS**, **macOS**, and **tvOS**) built with **SwiftUI** and **SwiftData** to track and grow the performance of the Mentor 360 business—starting with **Partner Conversations** in v1.

Configured for a **Personal Development Team** out of the box (no paid Apple Developer capabilities required), with a local SwiftData store and pluggable mutation hooks ready to connect to a **Django** backend.

---

## Architecture Overview

- **`Packages/Mentor360Core`** *(iOS, macOS, tvOS)*
  - SwiftData models (`Partner`, `Contact`, `PartnerUpdate`, `UpdateAttachment`, `PartnerTag`), curated domain enums, `Mentor360SchemaV1` (`VersionedSchema`), and `Mentor360MigrationPlan`.
  - `ModelContainerFactory` configured for local SwiftData persistence (`cloudKitDatabase: .none`) plus in-memory containers for previews and tests.
  - `PartnerService` domain write layer enforcing invariants (single primary contact per partner, denormalized `nextFollowUpDate` / `lastUpdateAt`, 25 MB attachment guardrail, case-insensitive tag deduplication).
  - `SyncCoordinator` & `PartnerSyncHook` emitting typed `PartnerSyncEvent`s on every create, update, and delete so a Django REST/GraphQL client can be wired in without changing SwiftUI views or SwiftData models.
  - `PartnerMetricsCalculator` powering the tvOS Executive Overview and future business KPI modules.
  - `SampleDataSeeder` for loading realistic demo partners in `Debug` builds.
- **`Packages/PartnersFeature`** *(iOS, macOS)*
  - Adaptive `NavigationSplitView` (macOS) and tabbed `NavigationStack` (iOS) UI for Partners and Follow-ups.
  - Search across partners, contacts, and tags; filters by Status, Partner Type, Priority, Tag, Needs Follow-up, and Archived; sorting by Last Updated, Next Follow-up, Priority, or Name.
  - Contact management with 1-tap Email / Call / Message / LinkedIn quick actions and **Apple Contacts import** (`CNContactPickerViewController` on iOS, `CNContactStore` searchable sheet on macOS).
  - Reverse-chronological Partner Updates with participants, outcome/sentiment, next step & follow-up dates, photo/file/PDF attachments (`@Attribute(.externalStorage)`), and system **QuickLook** preview.
- **`Packages/DashboardTVFeature`** *(tvOS)*
  - Read-only 10-foot **Executive Overview** wallboard: top KPI summary cards, Partner Stage Breakdown bar, Recent Updates horizontal rail, and focusable Partner grid with read-only Partner detail and inline image attachment previews.
- **`Apps/Mentor360`** *(Multiplatform iOS + macOS)* & **`Apps/Mentor360TV`** *(tvOS)*
  - Thin SwiftUI app shells, Personal-Team-compatible macOS App Sandbox entitlements, `Info.plist`, and asset catalogs.

---

## Getting Started on macOS

### Prerequisites
- macOS with Xcode installed (targeting OS 27, or adjust `deploymentTarget` in `project.yml`)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen):
  ```bash
  brew install xcodegen
  ```

### Generate & Open the Xcode Project
```bash
xcodegen generate
open Mentor360.xcodeproj
```

### Signing (Personal Development Team)
1. Select the **`Mentor360`** target in Xcode → **Signing & Capabilities** and choose your **Personal Team** (no paid Apple Developer capabilities such as iCloud or Push Notifications are enabled).
2. Repeat for **`Mentor360TV`** if running on Apple TV / tvOS Simulator.
3. *(Optional)* To explore the UI immediately with sample data, open **Settings → Developer Tools → Load Sample Mentor 360 Partners** in a `Debug` build (or press **Load Sample Data** on the tvOS dashboard).

### Hooking Up a Django Backend Later
Every create, update, and delete flows through `PartnerService` and emits a `PartnerSyncEvent` into `SyncCoordinator`. To sync with Django:
1. Implement `PartnerSyncHook` (`func handle(event: PartnerSyncEvent) async`) backed by `URLSession` calls to your Django API (macOS App Sandbox already includes `com.apple.security.network.client`).
2. Register your hook in `Apps/Mentor360/Mentor360App.swift` (and `Apps/Mentor360TV/Mentor360TVApp.swift`) via `coordinator.registerHook(djangoHook, mode: .remoteConnected(endpointDescription: "..."))`.

### Running Unit Tests
```bash
swift test --package-path Packages/Mentor360Core
```

---

## Planned Future Modules
1. Remote sync adapter for the Django backend (`PartnerSyncHook`)
2. Partner Pipeline & Deals / Agreements
3. Business KPIs & Performance Dashboards (Revenue, Referrals, Targets)
4. Follow-up Tasks, Reminders & Meeting Scheduling
5. Mentor / Client / Cohort Tracking
