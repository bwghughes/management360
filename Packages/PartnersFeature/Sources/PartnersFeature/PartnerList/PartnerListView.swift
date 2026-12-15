import Mentor360Core
import SwiftData
import SwiftUI

enum PartnerSortOption: String, CaseIterable, Identifiable {
    case lastUpdated
    case nextFollowUp
    case priority
    case alphabetical

    var id: String { rawValue }

    var label: String {
        switch self {
        case .lastUpdated: "Recently Updated"
        case .nextFollowUp: "Next Follow-up"
        case .priority: "Priority"
        case .alphabetical: "Name (A–Z)"
        }
    }
}

struct PartnerListFilter: Equatable {
    var status: PartnerStatus?
    var partnerType: PartnerType?
    var priority: PartnerPriority?
    var tagID: UUID?
    var needsFollowUpOnly = false
    var includeArchived = false

    var isActive: Bool {
        status != nil
            || partnerType != nil
            || priority != nil
            || tagID != nil
            || needsFollowUpOnly
            || includeArchived
    }

    mutating func reset() {
        status = nil
        partnerType = nil
        priority = nil
        tagID = nil
        needsFollowUpOnly = false
        includeArchived = false
    }
}

struct PartnerListContentView: View {
    let partners: [Partner]
    let allTags: [PartnerTag]

    @Binding var selectedPartnerID: UUID?
    @Binding var searchText: String
    @Binding var filter: PartnerListFilter
    @Binding var sortOption: PartnerSortOption

    let onAddPartner: () -> Void
    let onQuickLogUpdate: (Partner) -> Void
    let onToggleArchive: (Partner) -> Void
    let onDeletePartner: (Partner) -> Void

    private var filteredAndSortedPartners: [Partner] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        let filtered = partners.filter { partner in
            if !filter.includeArchived && partner.isArchived {
                return false
            }
            if let status = filter.status, partner.status != status {
                return false
            }
            if let type = filter.partnerType, partner.partnerType != type {
                return false
            }
            if let priority = filter.priority, partner.priority != priority {
                return false
            }
            if let tagID = filter.tagID, !(partner.tags ?? []).contains(where: { $0.id == tagID }) {
                return false
            }
            if filter.needsFollowUpOnly && !partner.followUpUrgency().needsAttention {
                return false
            }

            if !query.isEmpty {
                let matchesPartner = partner.name.localizedCaseInsensitiveContains(query)
                    || partner.overviewNotes.localizedCaseInsensitiveContains(query)
                    || partner.location.localizedCaseInsensitiveContains(query)
                let matchesContacts = (partner.contacts ?? []).contains {
                    $0.fullName.localizedCaseInsensitiveContains(query)
                        || $0.email.localizedCaseInsensitiveContains(query)
                        || $0.roleTitle.localizedCaseInsensitiveContains(query)
                }
                let matchesTags = (partner.tags ?? []).contains {
                    $0.name.localizedCaseInsensitiveContains(query)
                }
                return matchesPartner || matchesContacts || matchesTags
            }

            return true
        }

        return filtered.sorted { lhs, rhs in
            switch sortOption {
            case .lastUpdated:
                return lhs.effectiveActivityDate > rhs.effectiveActivityDate
            case .nextFollowUp:
                switch (lhs.nextFollowUpDate, rhs.nextFollowUpDate) {
                case let (lDate?, rDate?):
                    if lDate != rDate { return lDate < rDate }
                    return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
                case (.some, .none):
                    return true
                case (.none, .some):
                    return false
                case (.none, .none):
                    return lhs.effectiveActivityDate > rhs.effectiveActivityDate
                }
            case .priority:
                if lhs.priority.sortOrder != rhs.priority.sortOrder {
                    return lhs.priority.sortOrder < rhs.priority.sortOrder
                }
                return lhs.effectiveActivityDate > rhs.effectiveActivityDate
            case .alphabetical:
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }
    }

    var body: some View {
        Group {
            if partners.isEmpty {
                ContentUnavailableView {
                    Label("No Partners Yet", systemImage: "building.2")
                } description: {
                    Text("Start tracking Mentor 360 partner conversations by adding your first partner organization.")
                } actions: {
                    Button("Add Partner", action: onAddPartner)
                        .buttonStyle(.borderedProminent)
                }
            } else if filteredAndSortedPartners.isEmpty {
                ContentUnavailableView {
                    Label("No Matching Partners", systemImage: "line.3.horizontal.decrease.circle")
                } description: {
                    Text("Try clearing a filter or broadening your search.")
                } actions: {
                    if filter.isActive {
                        Button("Reset Filters") { filter.reset() }
                            .buttonStyle(.bordered)
                    }
                }
            } else {
                #if os(macOS)
                List(selection: $selectedPartnerID) {
                    listRowsContent
                }
                .listStyle(.inset)
                #else
                List {
                    listRowsContent
                }
                .listStyle(.insetGrouped)
                #endif
            }
        }
        .searchable(text: $searchText, prompt: "Search partners, contacts, or tags")
    }

    @ViewBuilder
    private var listRowsContent: some View {
        if filter.isActive {
            activeFilterBanner
        }

        ForEach(filteredAndSortedPartners) { partner in
            NavigationLink(value: partner.id) {
                PartnerRowView(partner: partner)
            }
            .tag(partner.id)
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button {
                    onQuickLogUpdate(partner)
                } label: {
                    Label("Log Update", systemImage: "plus.bubble")
                }
                .tint(.accentColor)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(role: .destructive) {
                    onDeletePartner(partner)
                } label: {
                    Label("Delete", systemImage: "trash")
                }

                Button {
                    onToggleArchive(partner)
                } label: {
                    Label(
                        partner.isArchived ? "Unarchive" : "Archive",
                        systemImage: partner.isArchived ? "tray.and.arrow.up" : "archivebox"
                    )
                }
                .tint(.orange)
            }
        }
    }

    private var activeFilterBanner: some View {
        HStack {
            Label("Filters Active", systemImage: "line.3.horizontal.decrease.circle.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.accentColor)
            Spacer()
            Button("Reset") {
                filter.reset()
            }
            .font(.caption.weight(.semibold))
        }
    }
}
