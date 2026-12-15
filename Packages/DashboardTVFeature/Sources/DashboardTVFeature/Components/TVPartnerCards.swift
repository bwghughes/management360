import Mentor360Core
import SwiftUI

struct TVUpdateCard: View {
    let update: PartnerUpdate

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: update.interactionType.systemImage)
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)
                Text(update.partner?.name ?? "Partner")
                    .font(.headline)
                    .lineLimit(1)
                Spacer(minLength: 6)
                if update.sentiment != .unspecified {
                    Image(systemName: update.sentiment.systemImage)
                        .foregroundStyle(update.sentiment.tvColor)
                }
            }

            Text(update.displayTitle)
                .font(.title3.weight(.semibold))
                .lineLimit(1)

            if !update.notes.isEmpty {
                Text(update.notes)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            Spacer(minLength: 0)

            HStack {
                if !update.sortedParticipants.isEmpty {
                    Label(
                        update.sortedParticipants.map(\.fullName).joined(separator: ", "),
                        systemImage: "person.2.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }

                Spacer(minLength: 8)

                Text(update.occurredAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(26)
        .frame(width: 480, height: 260, alignment: .topLeading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct TVPartnerCard: View {
    let partner: Partner

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                TVStatusBadge(
                    text: partner.status.displayName,
                    systemImage: partner.status.systemImage,
                    color: partner.status.tvColor
                )
                Spacer()
                if partner.priority == .high {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.red)
                }
            }

            Text(partner.name)
                .font(.title3.weight(.bold))
                .lineLimit(2)

            Label(partner.partnerType.displayName, systemImage: partner.partnerType.systemImage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            if let primary = partner.primaryContact {
                Label(primary.fullName, systemImage: "person.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack {
                if let followUp = partner.nextFollowUpDate {
                    let urgency = partner.followUpUrgency()
                    Label(
                        followUp.formatted(date: .abbreviated, time: .omitted),
                        systemImage: urgency == .overdue ? "exclamationmark.circle.fill" : "calendar"
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(urgency.tvColor)
                } else if let lastUpdate = partner.lastUpdateAt {
                    Text("Updated \(lastUpdate, style: .relative)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("No updates yet")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("\((partner.updates ?? []).count) updates")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity, minHeight: 260, alignment: .topLeading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
