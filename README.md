# Mentor 360 (`management360`)

Multiplatform Apple application (**iOS**, **macOS**, and **tvOS**) built with **SwiftUI**, **SwiftData**, and **private CloudKit sync** to track and grow the performance of the Mentor 360 business—starting with **Partner Conversations** in v1.

---

## Architecture Overview

- **`Packages/Mentor360Core`** *(iOS, macOS, tvOS)*
  - CloudKit-safe SwiftData models (`Partner`, `Contact`, `PartnerUpdate`, `UpdateAttachment`, `PartnerTag`), curated domain enums, `Mentor360SchemaV1` (`VersionedSchema`), and `Mentor360MigrationPlan`.
  - `ModelContainerFactory` targeting private CloudKit container `iCloud.com.mentor360.app` with automatic local-store fallback when running unsigned.
  - `PartnerService` domain write layer enforcing invariants (single primary contact per partner, denormalized `nextFollowUpDate` / `lastUpdateAt`, 25 MB attachment guardrail, case-insensitive tag deduplication) and providing a clean seam for future team sharing (`CKSyncEngine` / shared workspaces).
  - `PartnerMetricsCalculator` powering the tvOS Executive Overview and future business KPI modules.
  - `CloudKitSyncMonitor` and `SampleDataSeeder`.
- **`Packages/PartnersFeature`** *(iOS, macOS)*
  - Adaptive `NavigationSplitView` (macOS) and tabbed `NavigationStack` (iOS) UI for Partners and Follow-ups.
  - Search across partners, contacts, and tags; filters by Status, Partner Type, Priority, Tag, Needs Follow-up, and Archived; sorting by Last Updated, Next Follow-up, Priority, or Name.
  - Contact management with 1-tap Email / Call / Message / LinkedIn quick actions and **Apple Contacts import** (`CNContactPickerViewController` on iOS, `CNContactStore` searchable sheet on macOS).
  - Reverse-chronological Partner Updates with participants, outcome/sentiment, next step & follow-up dates, photo/file/PDF attachments (`@Attribute(.externalStorage)`), and system **QuickLook** preview.
- **`Packages/DashboardTVFeature`** *(tvOS)*
  - Read-only 10-foot **Executive Overview** wallboard: top KPI summary cards, Partner Stage Breakdown bar, Recent Updates horizontal rail, and focusable Partner grid with read-only Partner detail and inline image attachment previews.
- **`Apps/Mentor360`** *(Multiplatform iOS + macOS)* & **`Apps/Mentor360TV`** *(tvOS)*
  - Thin SwiftUI app shells, per-platform entitlements, `Info.plist`, and asset catalogs.

---

## Getting Started on macOS

### Prerequisites
- macOS with Xcode installed (beta SDK targeting OS 27, or adjust `deploymentTarget` in `project.yml`)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen):
  ```bash
  brew install xcodegen
  ```

### Generate & Open the Xcode Project
```bash
xcodegen generate
open Mentor360.xcodeproj
```

### Configure Signing & CloudKit
1. Select the **`Mentor360`** target in Xcode → **Signing & Capabilities**:
   - Choose your Apple Developer **Team**.
   - Confirm **iCloud** (`CloudKit`) is enabled and checked for container `iCloud.com.mentor360.app` (create it in Apple Developer Portal if this is your first run).
   - Confirm **Push Notifications** and **Background Modes → Remote notifications** are enabled.
2. Repeat step 1 for the **`Mentor360TV`** target using the **same** `iCloud.com.mentor360.app` container so iPhone, Mac, and Apple TV sync the same private partner dataset.
3. *(Optional)* If you want to test immediately with sample data before entering live records, open **Settings → Developer Tools → Load Sample Mentor 360 Partners** in a `Debug` build.

### Running Unit Tests
Run the `Mentor360Core` Swift Testing suite directly from macOS Terminal or Xcode's Test Navigator:
```bash
swift test --package-path Packages/Mentor360Core
```
*(Or in Xcode, open `Mentor360.xcodeproj` and run `Mentor360CoreTests` from the Test Navigator.)*

---

## Planned Future Modules
The modular package layout and versioned SwiftData schema are designed to support upcoming Mentor 360 modules:
1. Partner Pipeline & Deals / Agreements
2. Business KPIs & Performance Dashboards (Revenue, Referrals, Targets)
3. Follow-up Tasks, Reminders & Meeting Scheduling
4. Mentor / Client / Cohort Tracking
5. Team Sharing (CloudKit shared zones / `CKSyncEngine`)
