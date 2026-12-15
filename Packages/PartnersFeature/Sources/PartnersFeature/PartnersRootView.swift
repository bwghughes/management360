import Mentor360Core
import SwiftData
import SwiftUI

/// Primary v1 entry view for the Partners module across iOS and macOS.
///
/// Designed as a self-contained feature root so future Mentor 360 modules
/// (Dashboard, Pipeline, Follow-ups, Mentors) can mount alongside it in the app shell.
public struct PartnersRootView: View {
    public enum SectionMode: String, CaseIterable, Identifiable {
        case partners
        case followUps

        public var id: String { rawValue }

        var title: String {
            switch self {
            case .partners: "Partners"
            case .followUps: "Follow-ups"
            }
        }

        var systemImage: String {
            switch self {
            case .partners: "building.2"
            case .followUps: "calendar.badge.clock"
            }
        }
    }

    private let syncCoordinator: SyncCoordinator

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Partner.name) private var partners: [Partner]
    @Query(sort: \PartnerTag.name) private var tags: [PartnerTag]

    @State private var sectionMode: SectionMode = .partners
    @State private var selectedPartnerID: UUID?
    @State private var searchText = ""
    @State private var filter = PartnerListFilter()
    @State private var sortOption: PartnerSortOption = .lastUpdated

    @State private var isCreatingPartner = false
    @State private var quickUpdateTargetPartner: Partner?
    @State private var isShowingQuickUpdate = false
    @State private var isShowingSettings = false
    @State private var errorMessage: String?
    #if os(iOS)
    @State private var followUpNavigationPath = NavigationPath()
    #endif

    public init(syncCoordinator: SyncCoordinator) {
        self.syncCoordinator = syncCoordinator
    }

    private var selectedPartner: Partner? {
        guard let selectedPartnerID else { return nil }
        return partners.first(where: { $0.id == selectedPartnerID })
    }

    private var attentionFollowUpCount: Int {
        partners.filter { !$0.isArchived && $0.followUpUrgency().needsAttention }.count
    }

    public var body: some View {
        Group {
            #if os(macOS)
            macOSLayout
            #else
            iOSLayout
            #endif
        }
        .environment(syncCoordinator)
    }

    // MARK: - macOS Adaptive Split Layout

    #if os(macOS)
    private var macOSLayout: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                Picker("View", selection: $sectionMode) {
                    Text("Partners").tag(SectionMode.partners)
                    Text(attentionFollowUpCount > 0 ? "Follow-ups (\(attentionFollowUpCount))" : "Follow-ups")
                        .tag(SectionMode.followUps)
                }
                .pickerStyle(.segmented)
                .padding([.horizontal, .top], 12)
                .padding(.bottom, 8)

                switch sectionMode {
                case .partners:
                    partnerListView
                case .followUps:
                    FollowUpsView(
                        partners: partners,
                        onSelectPartner: { partner in
                            selectedPartnerID = partner.id
                        },
                        onQuickLogUpdate: { partner in
                            quickUpdateTargetPartner = partner
                            isShowingQuickUpdate = true
                        },
                        onMarkComplete: completeFollowUp
                    )
                }
            }
            .navigationTitle("Mentor 360")
            .navigationSplitViewColumnWidth(min: 290, ideal: 340)
            .toolbar {
                sharedToolbarContent
            }
        } detail: {
            if let partner = selectedPartner {
                PartnerDetailView(partner: partner)
            } else {
                ContentUnavailableView(
                    "Select a Partner",
                    systemImage: "building.2",
                    description: Text("Choose a partner from the list to review contacts, updates, and follow-ups, or create a new partner.")
                )
            }
        }
        .modifier(SharedSheetsModifier(
            syncCoordinator: syncCoordinator,
            partners: partners,
            isCreatingPartner: $isCreatingPartner,
            isShowingQuickUpdate: $isShowingQuickUpdate,
            quickUpdateTargetPartner: $quickUpdateTargetPartner,
            isShowingSettings: $isShowingSettings,
            errorMessage: $errorMessage,
            onPartnerCreated: { partner in
                selectedPartnerID = partner.id
            }
        ))
    }
    #endif

    // MARK: - iOS Navigation Layout

    #if os(iOS)
    private var iOSLayout: some View {
        TabView(selection: $sectionMode) {
            NavigationStack {
                partnerListView
                    .navigationTitle("Partners")
                    .navigationDestination(for: UUID.self) { partnerID in
                        if let partner = partners.first(where: { $0.id == partnerID }) {
                            PartnerDetailView(partner: partner)
                        } else {
                            ContentUnavailableView("Partner Not Found", systemImage: "building.2")
                        }
                    }
                    .toolbar {
                        sharedToolbarContent
                    }
            }
            .tabItem {
                Label("Partners", systemImage: "building.2")
            }
            .tag(SectionMode.partners)

            NavigationStack(path: $followUpNavigationPath) {
                FollowUpsView(
                    partners: partners,
                    onSelectPartner: { partner in
                        followUpNavigationPath.append(partner.id)
                    },
                    onQuickLogUpdate: { partner in
                        quickUpdateTargetPartner = partner
                        isShowingQuickUpdate = true
                    },
                    onMarkComplete: completeFollowUp
                )
                .navigationDestination(for: UUID.self) { partnerID in
                    if let partner = partners.first(where: { $0.id == partnerID }) {
                        PartnerDetailView(partner: partner)
                    } else {
                        ContentUnavailableView("Partner Not Found", systemImage: "building.2")
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isShowingSettings = true
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    }
                }
            }
            .tabItem {
                Label("Follow-ups", systemImage: "calendar.badge.clock")
            }
            .badge(attentionFollowUpCount)
            .tag(SectionMode.followUps)
        }
        .modifier(SharedSheetsModifier(
            syncCoordinator: syncCoordinator,
            partners: partners,
            isCreatingPartner: $isCreatingPartner,
            isShowingQuickUpdate: $isShowingQuickUpdate,
            quickUpdateTargetPartner: $quickUpdateTargetPartner,
            isShowingSettings: $isShowingSettings,
            errorMessage: $errorMessage,
            onPartnerCreated: { partner in
                selectedPartnerID = partner.id
            }
        ))
    }
    #endif

    private var partnerListView: some View {
        PartnerListContentView(
            partners: partners,
            allTags: tags,
            selectedPartnerID: $selectedPartnerID,
            searchText: $searchText,
            filter: $filter,
            sortOption: $sortOption,
            onAddPartner: { isCreatingPartner = true },
            onQuickLogUpdate: { partner in
                quickUpdateTargetPartner = partner
                isShowingQuickUpdate = true
            },
            onToggleArchive: toggleArchive,
            onDeletePartner: deletePartner
        )
    }

    @ToolbarContentBuilder
    private var sharedToolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                isCreatingPartner = true
            } label: {
                Label("Add Partner", systemImage: "plus")
            }

            if !partners.filter({ !$0.isArchived }).isEmpty {
                Button {
                    quickUpdateTargetPartner = selectedPartner
                    isShowingQuickUpdate = true
                } label: {
                    Label("Quick Log Update", systemImage: "plus.bubble")
                }
            }

            filterAndSortMenu

            Button {
                isShowingSettings = true
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        }
    }

    private var filterAndSortMenu: some View {
        Menu {
            Section("Sort By") {
                Picker("Sort", selection: $sortOption) {
                    ForEach(PartnerSortOption.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
            }

            Section("Quick Filters") {
                Toggle("Needs Follow-up", isOn: $filter.needsFollowUpOnly)
                Toggle("Show Archived", isOn: $filter.includeArchived)
            }

            Menu("Status") {
                Button("All Statuses") { filter.status = nil }
                Divider()
                ForEach(PartnerStatus.allCases) { status in
                    Button {
                        filter.status = status
                    } label: {
                        Label(
                            status.displayName,
                            systemImage: filter.status == status ? "checkmark" : status.systemImage
                        )
                    }
                }
            }

            Menu("Partner Type") {
                Button("All Types") { filter.partnerType = nil }
                Divider()
                ForEach(PartnerType.allCases) { type in
                    Button {
                        filter.partnerType = type
                    } label: {
                        Label(
                            type.displayName,
                            systemImage: filter.partnerType == type ? "checkmark" : type.systemImage
                        )
                    }
                }
            }

            Menu("Priority") {
                Button("All Priorities") { filter.priority = nil }
                Divider()
                ForEach(PartnerPriority.allCases) { priority in
                    Button {
                        filter.priority = priority
                    } label: {
                        Text(filter.priority == priority ? "✓ \(priority.displayName)" : priority.displayName)
                    }
                }
            }

            if !tags.isEmpty {
                Menu("Tag") {
                    Button("All Tags") { filter.tagID = nil }
                    Divider()
                    ForEach(tags) { tag in
                        Button {
                            filter.tagID = tag.id
                        } label: {
                            Text(filter.tagID == tag.id ? "✓ \(tag.name)" : tag.name)
                        }
                    }
                }
            }

            if filter.isActive {
                Divider()
                Button("Reset All Filters", role: .destructive) {
                    filter.reset()
                }
            }
        } label: {
            Label(
                "Filter & Sort",
                systemImage: filter.isActive
                    ? "line.3.horizontal.decrease.circle.fill"
                    : "line.3.horizontal.decrease.circle"
            )
        }
    }

    // MARK: - Actions

    private func completeFollowUp(_ partner: Partner) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).completeNextFollowUp(for: partner)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func toggleArchive(_ partner: Partner) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).setArchived(partner, isArchived: !partner.isArchived)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deletePartner(_ partner: Partner) {
        if selectedPartnerID == partner.id {
            selectedPartnerID = nil
        }
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).deletePartner(partner)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct SharedSheetsModifier: ViewModifier {
    let syncCoordinator: SyncCoordinator
    let partners: [Partner]

    @Binding var isCreatingPartner: Bool
    @Binding var isShowingQuickUpdate: Bool
    @Binding var quickUpdateTargetPartner: Partner?
    @Binding var isShowingSettings: Bool
    @Binding var errorMessage: String?

    let onPartnerCreated: (Partner) -> Void

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isCreatingPartner) {
                PartnerEditorSheet(mode: .create, onCreated: onPartnerCreated)
            }
            .sheet(isPresented: $isShowingQuickUpdate) {
                UpdateComposerSheet(
                    mode: .quickCreate(
                        partners: partners,
                        initialPartner: quickUpdateTargetPartner
                    )
                )
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsSheetView(syncCoordinator: syncCoordinator)
            }
            .alert(
                "Error",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
    }
}
