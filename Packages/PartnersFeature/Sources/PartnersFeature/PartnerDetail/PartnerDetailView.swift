import Mentor360Core
import QuickLook
import SwiftData
import SwiftUI

struct PartnerDetailView: View {
    let partner: Partner

    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(SyncCoordinator.self) private var syncCoordinator: SyncCoordinator?

    @State private var isEditingPartner = false
    @State private var isAddingContact = false
    @State private var isImportingAppleContact = false
    @State private var importedContactDraft: ContactDraft?
    @State private var editingContact: Contact?

    @State private var isAddingUpdate = false
    @State private var editingUpdate: PartnerUpdate?

    @State private var quickLookURL: URL?
    @State private var actionErrorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard

                if let nextFollowUpDate = partner.nextFollowUpDate {
                    followUpBanner(date: nextFollowUpDate)
                }

                contactsSection

                updatesSection
            }
            .padding()
        }
        .navigationTitle(partner.name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    isAddingUpdate = true
                } label: {
                    Label("Add Update", systemImage: "plus.bubble")
                }

                Menu {
                    Button("Edit Partner", systemImage: "pencil") {
                        isEditingPartner = true
                    }
                    Button("Add Contact", systemImage: "person.badge.plus") {
                        isAddingContact = true
                    }
                    Button("Import from Apple Contacts", systemImage: "person.crop.circle.badge.plus") {
                        isImportingAppleContact = true
                    }
                    Divider()
                    Button(
                        partner.isArchived ? "Unarchive Partner" : "Archive Partner",
                        systemImage: partner.isArchived ? "tray.and.arrow.up" : "archivebox"
                    ) {
                        toggleArchive()
                    }
                } label: {
                    Label("More Actions", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $isEditingPartner) {
            PartnerEditorSheet(mode: .edit(partner: partner))
        }
        .sheet(isPresented: $isAddingContact) {
            ContactEditorSheet(mode: .create(partner: partner))
        }
        .sheet(item: $editingContact) { contact in
            ContactEditorSheet(mode: .edit(contact: contact))
        }
        .sheet(isPresented: $isImportingAppleContact) {
            AppleContactsPickerSheet(
                onSelect: { draft in
                    isImportingAppleContact = false
                    importedContactDraft = draft
                },
                onCancel: {
                    isImportingAppleContact = false
                }
            )
        }
        .sheet(
            isPresented: Binding(
                get: { importedContactDraft != nil },
                set: { if !$0 { importedContactDraft = nil } }
            )
        ) {
            if let draft = importedContactDraft {
                ContactEditorSheet(mode: .create(partner: partner, initialDraft: draft))
            }
        }
        .sheet(isPresented: $isAddingUpdate) {
            UpdateComposerSheet(mode: .create(partner: partner))
        }
        .sheet(item: $editingUpdate) { update in
            UpdateComposerSheet(mode: .edit(update: update))
        }
        .quickLookPreview($quickLookURL)
        .alert(
            "Unable to Complete Action",
            isPresented: Binding(
                get: { actionErrorMessage != nil },
                set: { if !$0 { actionErrorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(actionErrorMessage ?? "")
        }
    }

    // MARK: - Header Card

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Menu {
                    ForEach(PartnerStatus.allCases) { status in
                        Button {
                            updateStatus(status)
                        } label: {
                            Label(status.displayName, systemImage: status.systemImage)
                        }
                    }
                } label: {
                    BadgePill(
                        text: partner.status.displayName,
                        systemImage: partner.status.systemImage,
                        color: partner.status.tintColor
                    )
                }
                .crossPlatformBorderlessMenuStyle()

                Menu {
                    ForEach(PartnerPriority.allCases) { priority in
                        Button(priority.displayName) {
                            updatePriority(priority)
                        }
                    }
                } label: {
                    BadgePill(
                        text: "\(partner.priority.displayName) Priority",
                        color: partner.priority.tintColor
                    )
                }
                .crossPlatformBorderlessMenuStyle()

                BadgePill(
                    text: partner.partnerType.displayName,
                    systemImage: partner.partnerType.systemImage,
                    color: .secondary
                )

                if partner.isArchived {
                    BadgePill(text: "Archived", systemImage: "archivebox", color: .secondary)
                }

                Spacer(minLength: 0)
            }

            if !partner.location.isEmpty || partner.websiteURL != nil {
                HStack(spacing: 16) {
                    if !partner.location.isEmpty {
                        Label(partner.location, systemImage: "mappin.and.ellipse")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if let websiteURL = partner.websiteURL {
                        Button {
                            openURL(websiteURL)
                        } label: {
                            Label(partner.websiteURLString, systemImage: "globe")
                                .font(.subheadline)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                    }
                }
            }

            if !partner.sortedTags.isEmpty {
                WrappingChipLayout(spacing: 6) {
                    ForEach(partner.sortedTags) { tag in
                        TagChip(tag: tag)
                    }
                }
            }

            if !partner.overviewNotes.isEmpty {
                Text(partner.overviewNotes)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Follow-up Banner

    private func followUpBanner(date: Date) -> some View {
        let urgency = partner.followUpUrgency()
        let accent = urgency.tintColor

        return HStack(spacing: 12) {
            Image(systemName: urgency == .overdue ? "exclamationmark.circle.fill" : "calendar.badge.clock")
                .font(.title2)
                .foregroundStyle(accent)

            VStack(alignment: .leading, spacing: 2) {
                Text(urgency == .overdue ? "Overdue Follow-up" : "Next Follow-up")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent)
                if !partner.nextFollowUpSummary.isEmpty {
                    Text(partner.nextFollowUpSummary)
                        .font(.subheadline.weight(.medium))
                }
                Text(date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Mark Done") {
                completeNextFollowUp()
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
            .controlSize(.small)
        }
        .padding(14)
        .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Contacts Section

    private var contactsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Contacts")
                    .font(.title3.weight(.semibold))
                Text("\(partner.sortedContacts.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.14), in: Capsule())

                Spacer()

                Button {
                    isImportingAppleContact = true
                } label: {
                    Label("Import", systemImage: "person.crop.circle.badge.plus")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    isAddingContact = true
                } label: {
                    Label("Add", systemImage: "plus")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            if partner.sortedContacts.isEmpty {
                ContentUnavailableView {
                    Label("No Contacts Yet", systemImage: "person.2")
                } description: {
                    Text("Add key contacts manually or import them directly from Apple Contacts.")
                } actions: {
                    Button("Add Contact") { isAddingContact = true }
                    Button("Import from Apple Contacts") { isImportingAppleContact = true }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                VStack(spacing: 8) {
                    ForEach(partner.sortedContacts) { contact in
                        ContactRowView(
                            contact: contact,
                            onEdit: { editingContact = contact },
                            onSetPrimary: { setPrimary(contact) },
                            onDelete: { deleteContact(contact) }
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
        }
    }

    // MARK: - Updates Timeline

    private var updatesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Partner Updates")
                    .font(.title3.weight(.semibold))
                Text("\(partner.sortedUpdates.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.14), in: Capsule())

                Spacer()

                Button {
                    isAddingUpdate = true
                } label: {
                    Label("Log Update", systemImage: "plus.bubble.fill")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }

            if partner.sortedUpdates.isEmpty {
                ContentUnavailableView {
                    Label("No Conversation Updates", systemImage: "bubble.left.and.bubble.right")
                } description: {
                    Text("Log calls, meetings, emails, notes, next steps, and attachments to build this partner's history.")
                } actions: {
                    Button("Log First Update") { isAddingUpdate = true }
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(partner.sortedUpdates) { update in
                        UpdateCardView(
                            update: update,
                            onEdit: { editingUpdate = update },
                            onToggleFollowUp: { toggleFollowUp(update) },
                            onSelectAttachment: { previewAttachment($0) },
                            onDelete: { deleteUpdate(update) }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func updateStatus(_ status: PartnerStatus) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).setPartnerStatus(partner, to: status)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func updatePriority(_ priority: PartnerPriority) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).setPartnerPriority(partner, to: priority)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func toggleArchive() {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).setArchived(partner, isArchived: !partner.isArchived)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func setPrimary(_ contact: Contact) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).setPrimaryContact(contact)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func deleteContact(_ contact: Contact) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).deleteContact(contact)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func completeNextFollowUp() {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).completeNextFollowUp(for: partner)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func toggleFollowUp(_ update: PartnerUpdate) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).toggleFollowUpCompleted(for: update)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func deleteUpdate(_ update: PartnerUpdate) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator).deleteUpdate(update)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    private func previewAttachment(_ attachment: UpdateAttachment) {
        do {
            quickLookURL = try AttachmentPreviewHelper.writePreviewFile(for: attachment)
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }
}
