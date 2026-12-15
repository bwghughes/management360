import Mentor360Core
import SwiftData
import SwiftUI

struct FollowUpsView: View {
    let partners: [Partner]
    let onSelectPartner: (Partner) -> Void
    let onQuickLogUpdate: (Partner) -> Void
    let onMarkComplete: (Partner) -> Void

    private var activePartnersWithFollowUps: [Partner] {
        partners
            .filter { !$0.isArchived && $0.nextFollowUpDate != nil }
            .sorted { ($0.nextFollowUpDate ?? .distantFuture) < ($1.nextFollowUpDate ?? .distantFuture) }
    }

    private var overduePartners: [Partner] {
        activePartnersWithFollowUps.filter { $0.followUpUrgency() == .overdue }
    }

    private var upcomingSoonPartners: [Partner] {
        activePartnersWithFollowUps.filter { $0.followUpUrgency() == .upcomingSoon }
    }

    private var scheduledLaterPartners: [Partner] {
        activePartnersWithFollowUps.filter { $0.followUpUrgency() == .scheduledLater }
    }

    var body: some View {
        Group {
            if activePartnersWithFollowUps.isEmpty {
                ContentUnavailableView(
                    "All Caught Up",
                    systemImage: "checkmark.circle",
                    description: Text("No open partner follow-ups are scheduled. Add a follow-up date when logging an update to surface it here.")
                )
            } else {
                List {
                    if !overduePartners.isEmpty {
                        Section {
                            ForEach(overduePartners) { partner in
                                followUpRow(for: partner, accent: .red)
                            }
                        } header: {
                            Label("Overdue (\(overduePartners.count))", systemImage: "exclamationmark.circle.fill")
                                .foregroundStyle(.red)
                        }
                    }

                    if !upcomingSoonPartners.isEmpty {
                        Section {
                            ForEach(upcomingSoonPartners) { partner in
                                followUpRow(for: partner, accent: .orange)
                            }
                        } header: {
                            Label("Next 7 Days (\(upcomingSoonPartners.count))", systemImage: "calendar.badge.clock")
                                .foregroundStyle(.orange)
                        }
                    }

                    if !scheduledLaterPartners.isEmpty {
                        Section("Later (\(scheduledLaterPartners.count))") {
                            ForEach(scheduledLaterPartners) { partner in
                                followUpRow(for: partner, accent: .blue)
                            }
                        }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #else
                .listStyle(.inset)
                #endif
            }
        }
        .navigationTitle("Follow-ups")
    }

    private func followUpRow(for partner: Partner, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Button {
                    onSelectPartner(partner)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(partner.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        if !partner.nextFollowUpSummary.isEmpty {
                            Text(partner.nextFollowUpSummary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        if let date = partner.nextFollowUpDate {
                            Text(date.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(accent)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                BadgePill(text: partner.status.displayName, color: partner.status.tintColor)
            }

            HStack(spacing: 8) {
                Button {
                    onMarkComplete(partner)
                } label: {
                    Label("Mark Done", systemImage: "checkmark.circle")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    onQuickLogUpdate(partner)
                } label: {
                    Label("Log Update", systemImage: "plus.bubble")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
}
