import Mentor360Core
import SwiftUI

struct PartnerDetailTVView: View {
    let partner: Partner

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                headerSection

                if let nextFollowUpDate = partner.nextFollowUpDate {
                    followUpSection(date: nextFollowUpDate)
                }

                contactsSection

                updatesSection
            }
            .padding(.horizontal, 60)
            .padding(.vertical, 40)
        }
        .navigationTitle(partner.name)
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 16) {
                TVStatusBadge(
                    text: partner.status.displayName,
                    systemImage: partner.status.systemImage,
                    color: partner.status.tvColor
                )
                TVStatusBadge(
                    text: partner.partnerType.displayName,
                    systemImage: partner.partnerType.systemImage,
                    color: .secondary
                )
                TVStatusBadge(
                    text: "\(partner.priority.displayName) Priority",
                    color: partner.priority == .high ? .red : .blue
                )
                Spacer()
            }

            if !partner.location.isEmpty || !partner.websiteURLString.isEmpty {
                HStack(spacing: 32) {
                    if !partner.location.isEmpty {
                        Label(partner.location, systemImage: "mappin.and.ellipse")
                    }
                    if !partner.websiteURLString.isEmpty {
                        Label(partner.websiteURLString, systemImage: "globe")
                    }
                }
                .font(.headline)
                .foregroundStyle(.secondary)
            }

            if !partner.sortedTags.isEmpty {
                HStack(spacing: 12) {
                    ForEach(partner.sortedTags) { tag in
                        TVStatusBadge(text: tag.name, color: tag.colorToken.tvColor)
                    }
                }
            }

            if !partner.overviewNotes.isEmpty {
                Text(partner.overviewNotes)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func followUpSection(date: Date) -> some View {
        let urgency = partner.followUpUrgency()
        return HStack(spacing: 20) {
            Image(systemName: urgency == .overdue ? "exclamationmark.circle.fill" : "calendar.badge.clock")
                .font(.largeTitle)
                .foregroundStyle(urgency.tvColor)

            VStack(alignment: .leading, spacing: 4) {
                Text(urgency == .overdue ? "Overdue Follow-up" : "Next Follow-up")
                    .font(.headline)
                    .foregroundStyle(urgency.tvColor)
                if !partner.nextFollowUpSummary.isEmpty {
                    Text(partner.nextFollowUpSummary)
                        .font(.title3.weight(.semibold))
                }
                Text(date.formatted(date: .long, time: .omitted))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(28)
        .background(urgency.tvColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var contactsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Contacts (\(partner.sortedContacts.count))")
                .font(.title2.weight(.bold))

            if partner.sortedContacts.isEmpty {
                Text("No contacts recorded for this partner.")
                    .foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24) {
                        ForEach(partner.sortedContacts) { contact in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(contact.fullName)
                                        .font(.headline)
                                    Spacer()
                                    if contact.isPrimary {
                                        TVStatusBadge(text: "Primary", systemImage: "star.fill", color: .blue)
                                    }
                                }

                                if !contact.roleTitle.isEmpty {
                                    Text(contact.roleTitle)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }

                                if !contact.email.isEmpty {
                                    Label(contact.email, systemImage: "envelope")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }

                                if !contact.phone.isEmpty {
                                    Label(contact.phone, systemImage: "phone")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .padding(24)
                            .frame(width: 420, alignment: .leading)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .focusable()
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }

    private var updatesSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Recent Updates (\(partner.sortedUpdates.count))")
                .font(.title2.weight(.bold))

            if partner.sortedUpdates.isEmpty {
                Text("No conversation updates logged yet.")
                    .foregroundStyle(.secondary)
            } else {
                LazyVStack(spacing: 22) {
                    ForEach(partner.sortedUpdates) { update in
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 14) {
                                Image(systemName: update.interactionType.systemImage)
                                    .font(.title3)
                                    .foregroundStyle(Color.accentColor)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(update.displayTitle)
                                        .font(.headline)
                                    Text("\(update.interactionType.displayName) · \(update.occurredAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if update.sentiment != .unspecified {
                                    TVStatusBadge(
                                        text: update.sentiment.displayName,
                                        systemImage: update.sentiment.systemImage,
                                        color: update.sentiment.tvColor
                                    )
                                }
                            }

                            if !update.notes.isEmpty {
                                Text(update.notes)
                                    .font(.body)
                            }

                            if !update.sortedParticipants.isEmpty {
                                Label(
                                    update.sortedParticipants.map(\.fullName).joined(separator: ", "),
                                    systemImage: "person.2"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }

                            if !update.nextStep.isEmpty {
                                HStack(spacing: 10) {
                                    Image(systemName: update.isFollowUpCompleted ? "checkmark.circle.fill" : "arrow.turn.down.right")
                                        .foregroundStyle(update.isFollowUpCompleted ? .green : .orange)
                                    Text(update.nextStep)
                                        .font(.subheadline)
                                        .strikethrough(update.isFollowUpCompleted)
                                }
                            }

                            if !update.sortedAttachments.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(update.sortedAttachments) { attachment in
                                            if attachment.isImage, let image = TVImageHelper.image(from: attachment.data) {
                                                image
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 220, height: 140)
                                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                            } else {
                                                Label(
                                                    "\(attachment.filename) (\(attachment.formattedByteCount))",
                                                    systemImage: attachment.systemImage
                                                )
                                                .font(.caption)
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 10)
                                                .background(Color.secondary.opacity(0.18), in: Capsule())
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .padding(28)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .focusable()
                    }
                }
            }
        }
    }
}
