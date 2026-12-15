import Mentor360Core
import SwiftData
import SwiftUI

/// Read-only tvOS Executive Overview dashboard for Mentor 360.
///
/// Surfaces live CloudKit-synced KPI summary cards, partner stage breakdown,
/// a recent updates rail, and a filterable focus-driven partner grid.
public struct ExecutiveDashboardView: View {
    public enum GridFilter: Hashable, CaseIterable, Identifiable {
        case all
        case needsFollowUp
        case active
        case negotiating
        case inConversation
        case lead

        public var id: Self { self }

        var title: String {
            switch self {
            case .all: "All Partners"
            case .needsFollowUp: "Needs Follow-up"
            case .active: "Active"
            case .negotiating: "Negotiating"
            case .inConversation: "In Conversation"
            case .lead: "Leads"
            }
        }
    }

    private let syncMonitor: CloudKitSyncMonitor

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Partner.name) private var partners: [Partner]
    @Query(sort: \PartnerUpdate.occurredAt, order: .reverse) private var updates: [PartnerUpdate]

    @State private var selectedFilter: GridFilter = .all

    public init(syncMonitor: CloudKitSyncMonitor) {
        self.syncMonitor = syncMonitor
    }

    private var activePartners: [Partner] {
        partners.filter { !$0.isArchived }
    }

    private var metrics: PartnerDashboardMetrics {
        PartnerMetricsCalculator.calculate(partners: partners, updates: updates)
    }

    private var recentUpdates: [PartnerUpdate] {
        Array(
            updates
                .filter { $0.partner?.isArchived == false }
                .prefix(10)
        )
    }

    private var filteredPartners: [Partner] {
        activePartners
            .filter { partner in
                switch selectedFilter {
                case .all: true
                case .needsFollowUp: partner.followUpUrgency().needsAttention
                case .active: partner.status == .active
                case .negotiating: partner.status == .negotiating
                case .inConversation: partner.status == .inConversation
                case .lead: partner.status == .lead
                }
            }
            .sorted { $0.effectiveActivityDate > $1.effectiveActivityDate }
    }

    private let partnerGridColumns = [
        GridItem(.adaptive(minimum: 420, maximum: 540), spacing: 32)
    ]

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 46) {
                    headerBar

                    kpiStrip

                    TVStageBreakdownBar(
                        breakdown: metrics.stageBreakdown,
                        totalPartners: metrics.totalPartners
                    )

                    recentUpdatesSection

                    partnersGridSection
                }
                .padding(.horizontal, 64)
                .padding(.vertical, 44)
            }
            .navigationDestination(for: UUID.self) { partnerID in
                if let partner = partners.first(where: { $0.id == partnerID }) {
                    PartnerDetailTVView(partner: partner)
                } else {
                    ContentUnavailableView("Partner Unavailable", systemImage: "building.2")
                }
            }
            .task {
                await syncMonitor.refreshStatus()
            }
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Mentor 360")
                    .font(.largeTitle.weight(.bold))
                Text("Partner Conversations · Executive Overview")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            TVStatusBadge(
                text: syncMonitor.status.title,
                systemImage: syncMonitor.status.systemImage,
                color: syncMonitor.status == .syncingPrivateCloudKit ? .green : .orange
            )

            #if DEBUG
            if activePartners.isEmpty {
                Button("Load Sample Data") {
                    try? SampleDataSeeder.seedSamplePartners(in: modelContext)
                }
                .buttonStyle(.borderedProminent)
            }
            #endif
        }
    }

    // MARK: - KPI Summary Cards

    private var kpiStrip: some View {
        HStack(spacing: 28) {
            TVKPICard(
                title: "Active Partners",
                value: "\(metrics.activePartners)",
                subtitle: "Of \(metrics.totalPartners) total partners",
                systemImage: "checkmark.seal.fill",
                accentColor: .green
            )

            TVKPICard(
                title: "Active Pipeline",
                value: "\(metrics.activePipelinePartners)",
                subtitle: "Lead, In Conversation & Negotiating",
                systemImage: "bubble.left.and.bubble.right.fill",
                accentColor: .blue
            )

            TVKPICard(
                title: "Follow-ups Due",
                value: "\(metrics.totalFollowUpsDue)",
                subtitle: metrics.overdueFollowUps > 0
                    ? "\(metrics.overdueFollowUps) overdue · \(metrics.upcomingFollowUpsNext7Days) this week"
                    : "\(metrics.upcomingFollowUpsNext7Days) due in next 7 days",
                systemImage: metrics.overdueFollowUps > 0 ? "exclamationmark.circle.fill" : "calendar.badge.clock",
                accentColor: metrics.overdueFollowUps > 0 ? .red : .orange
            )

            TVKPICard(
                title: "Updates (7 Days)",
                value: "\(metrics.updatesLoggedLast7Days)",
                subtitle: "\(metrics.totalContacts) partner contacts tracked",
                systemImage: "chart.bar.fill",
                accentColor: .purple
            )
        }
    }

    // MARK: - Recent Updates Rail

    private var recentUpdatesSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Recent Partner Updates")
                .font(.title2.weight(.bold))

            if recentUpdates.isEmpty {
                Text("Partner updates logged on iPhone or Mac will appear here automatically via iCloud.")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(32)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 28) {
                        ForEach(recentUpdates) { update in
                            if let partnerID = update.partner?.id {
                                NavigationLink(value: partnerID) {
                                    TVUpdateCard(update: update)
                                }
                                .buttonStyle(.card)
                            }
                        }
                    }
                    .padding(.vertical, 16)
                }
                .focusSection()
            }
        }
    }

    // MARK: - Partner Grid

    private var partnersGridSection: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Partners")
                .font(.title2.weight(.bold))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(GridFilter.allCases) { filter in
                        Button {
                            selectedFilter = filter
                        } label: {
                            Text(filter.title)
                                .font(.headline)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                        .tint(selectedFilter == filter ? .accentColor : .secondary)
                    }
                }
                .padding(.vertical, 8)
            }
            .focusSection()

            if filteredPartners.isEmpty {
                Text("No partners match '\(selectedFilter.title)'.")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(32)
            } else {
                LazyVGrid(columns: partnerGridColumns, spacing: 32) {
                    ForEach(filteredPartners) { partner in
                        NavigationLink(value: partner.id) {
                            TVPartnerCard(partner: partner)
                        }
                        .buttonStyle(.card)
                    }
                }
                .focusSection()
            }
        }
    }
}
