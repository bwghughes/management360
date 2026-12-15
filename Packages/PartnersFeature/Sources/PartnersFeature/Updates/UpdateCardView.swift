import Mentor360Core
import SwiftUI

struct UpdateCardView: View {
    let update: PartnerUpdate
    let onEdit: () -> Void
    let onToggleFollowUp: () -> Void
    let onSelectAttachment: (UpdateAttachment) -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            headerRow

            if !update.notes.isEmpty {
                Text(update.notes)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
            }

            if !update.sortedParticipants.isEmpty {
                WrappingChipLayout(spacing: 6) {
                    ForEach(update.sortedParticipants) { participant in
                        Label(participant.fullName, systemImage: "person.fill")
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.12), in: Capsule())
                    }
                }
            }

            if !update.nextStep.isEmpty || update.followUpDate != nil {
                followUpBox
            }

            if !update.sortedAttachments.isEmpty {
                attachmentsStrip
            }
        }
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var headerRow: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: update.interactionType.systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 28, height: 28)
                .background(Color.accentColor.opacity(0.14), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(update.displayTitle)
                    .font(.headline)
                HStack(spacing: 6) {
                    Text(update.interactionType.displayName)
                    Text("·")
                    Text(update.occurredAt.formatted(date: .abbreviated, time: .shortened))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 6)

            if update.sentiment != .unspecified {
                BadgePill(
                    text: update.sentiment.displayName,
                    systemImage: update.sentiment.systemImage,
                    color: update.sentiment.tintColor
                )
            }

            Menu {
                Button("Edit Update", systemImage: "pencil", action: onEdit)
                if update.followUpDate != nil {
                    Button(
                        update.isFollowUpCompleted ? "Reopen Follow-up" : "Mark Follow-up Done",
                        systemImage: update.isFollowUpCompleted ? "arrow.uturn.backward" : "checkmark.circle",
                        action: onToggleFollowUp
                    )
                }
                Divider()
                Button("Delete Update", systemImage: "trash", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .crossPlatformBorderlessMenuStyle()
        }
    }

    private var followUpBox: some View {
        HStack(alignment: .center, spacing: 10) {
            if update.followUpDate != nil {
                Button(action: onToggleFollowUp) {
                    Image(systemName: update.isFollowUpCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(update.isFollowUpCompleted ? Color.green : Color.orange)
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: "arrow.turn.down.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                if !update.nextStep.isEmpty {
                    Text(update.nextStep)
                        .font(.subheadline.weight(.medium))
                        .strikethrough(update.isFollowUpCompleted)
                        .foregroundStyle(update.isFollowUpCompleted ? .secondary : .primary)
                }
                if let followUpDate = update.followUpDate {
                    Text("Follow-up: \(followUpDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(update.isFollowUpCompleted ? .secondary : .orange)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(10)
        .background(
            (update.isFollowUpCompleted ? Color.green : Color.orange).opacity(0.10),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
    }

    private var attachmentsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(update.sortedAttachments) { attachment in
                    Button {
                        onSelectAttachment(attachment)
                    } label: {
                        HStack(spacing: 8) {
                            if attachment.isImage, let image = AttachmentPreviewHelper.swiftUIImage(from: attachment.data) {
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 34, height: 34)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            } else {
                                Image(systemName: attachment.systemImage)
                                    .font(.body)
                                    .frame(width: 28, height: 28)
                                    .foregroundStyle(Color.accentColor)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Text(attachment.filename)
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                Text(attachment.formattedByteCount)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
