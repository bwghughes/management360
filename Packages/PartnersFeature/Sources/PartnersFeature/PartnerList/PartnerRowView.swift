import Mentor360Core
import SwiftUI

struct PartnerRowView: View {
    let partner: Partner

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(partner.name)
                    .font(.headline)
                    .lineLimit(1)

                Spacer(minLength: 4)

                BadgePill(
                    text: partner.status.displayName,
                    color: partner.status.tintColor
                )
            }

            HStack(spacing: 8) {
                if let primary = partner.primaryContact {
                    Label(primary.fullName, systemImage: "person")
                        .lineLimit(1)
                } else {
                    Label(partner.partnerType.displayName, systemImage: partner.partnerType.systemImage)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if let lastUpdateAt = partner.lastUpdateAt {
                    Text(lastUpdateAt, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                if partner.priority == .high {
                    Label("High", systemImage: "flame.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(PartnerPriority.high.tintColor)
                }

                if let followUp = partner.nextFollowUpDate {
                    let urgency = partner.followUpUrgency()
                    Label(
                        urgency == .overdue
                            ? "Overdue · \(followUp.formatted(date: .abbreviated, time: .omitted))"
                            : "Follow-up · \(followUp.formatted(date: .abbreviated, time: .omitted))",
                        systemImage: urgency == .overdue ? "exclamationmark.circle.fill" : "calendar"
                    )
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(urgency.tintColor)
                }

                Spacer(minLength: 0)

                if !partner.sortedTags.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(partner.sortedTags.prefix(2)) { tag in
                            Circle()
                                .fill(tag.colorToken.color)
                                .frame(width: 7, height: 7)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .opacity(partner.isArchived ? 0.65 : 1.0)
    }
}
