import Mentor360Core
import SwiftUI

struct ContactRowView: View {
    let contact: Contact
    let onEdit: () -> Void
    let onSetPrimary: () -> Void
    let onDelete: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                ZStack {
                    Circle()
                        .fill(contact.isPrimary ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.14))
                        .frame(width: 36, height: 36)
                    Text(contact.initials)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(contact.isPrimary ? Color.accentColor : Color.secondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(contact.fullName)
                            .font(.headline)
                        if contact.isPrimary {
                            BadgePill(text: "Primary", systemImage: "star.fill", color: .accentColor)
                        }
                    }

                    if !contact.roleTitle.isEmpty {
                        Text(contact.roleTitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    if !contact.email.isEmpty || !contact.phone.isEmpty {
                        HStack(spacing: 12) {
                            if !contact.email.isEmpty {
                                Label(contact.email, systemImage: "envelope")
                                    .lineLimit(1)
                            }
                            if !contact.phone.isEmpty {
                                Label(contact.phone, systemImage: "phone")
                                    .lineLimit(1)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 4)

                Menu {
                    Button("Edit Contact", systemImage: "pencil", action: onEdit)
                    if !contact.isPrimary {
                        Button("Make Primary Contact", systemImage: "star", action: onSetPrimary)
                    }
                    Divider()
                    Button("Delete Contact", systemImage: "trash", role: .destructive, action: onDelete)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .crossPlatformBorderlessMenuStyle()
            }

            if !contact.notes.isEmpty {
                Text(contact.notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 46)
            }

            quickActionBar
                .padding(.leading, 46)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var quickActionBar: some View {
        let hasAnyAction = contact.emailURL != nil
            || contact.phoneURL != nil
            || contact.smsURL != nil
            || contact.linkedInURL != nil

        if hasAnyAction {
            HStack(spacing: 8) {
                if let emailURL = contact.emailURL {
                    Button {
                        openURL(emailURL)
                    } label: {
                        Label("Email", systemImage: "envelope.fill")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                if let phoneURL = contact.phoneURL {
                    Button {
                        openURL(phoneURL)
                    } label: {
                        Label("Call", systemImage: "phone.fill")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                if let smsURL = contact.smsURL {
                    Button {
                        openURL(smsURL)
                    } label: {
                        Label("Message", systemImage: "message.fill")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                if let linkedInURL = contact.linkedInURL {
                    Button {
                        openURL(linkedInURL)
                    } label: {
                        Label("LinkedIn", systemImage: "link")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
    }
}
