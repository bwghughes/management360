import Mentor360Core
import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct UpdateComposerSheet: View {
    enum Mode {
        case create(partner: Partner)
        case quickCreate(partners: [Partner], initialPartner: Partner?)
        case edit(update: PartnerUpdate)

        var title: String {
            switch self {
            case .create: "Log Partner Update"
            case .quickCreate: "Quick Log Update"
            case .edit: "Edit Update"
            }
        }
    }

    let mode: Mode

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(SyncCoordinator.self) private var syncCoordinator: SyncCoordinator?

    @State private var selectedPartnerID: UUID?
    @State private var draft: PartnerUpdateDraft
    @State private var includeFollowUp: Bool
    @State private var followUpDatePickerValue: Date
    @State private var selectedParticipantIDs: Set<UUID>

    @State private var existingAttachments: [UpdateAttachment]
    @State private var removedAttachmentIDs: Set<UUID> = []
    @State private var pendingAttachments: [AttachmentDraft] = []
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var isShowingFileImporter = false

    @State private var errorMessage: String?

    private var availablePartners: [Partner] {
        switch mode {
        case .create(let partner):
            return [partner]
        case .quickCreate(let partners, _):
            return partners.filter { !$0.isArchived }
        case .edit(let update):
            return update.partner.map { [$0] } ?? []
        }
    }

    private var activePartner: Partner? {
        if let selectedPartnerID {
            return availablePartners.first(where: { $0.id == selectedPartnerID })
        }
        return availablePartners.first
    }

    init(mode: Mode) {
        self.mode = mode
        let defaultFollowUp = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()

        switch mode {
        case .create(let partner):
            _selectedPartnerID = State(initialValue: partner.id)
            _draft = State(initialValue: PartnerUpdateDraft())
            _includeFollowUp = State(initialValue: false)
            _followUpDatePickerValue = State(initialValue: defaultFollowUp)
            _selectedParticipantIDs = State(initialValue: partner.primaryContact.map { [$0.id] } ?? [])
            _existingAttachments = State(initialValue: [])

        case .quickCreate(let partners, let initialPartner):
            let chosen = initialPartner ?? partners.first(where: { !$0.isArchived })
            _selectedPartnerID = State(initialValue: chosen?.id)
            _draft = State(initialValue: PartnerUpdateDraft())
            _includeFollowUp = State(initialValue: false)
            _followUpDatePickerValue = State(initialValue: defaultFollowUp)
            _selectedParticipantIDs = State(initialValue: chosen?.primaryContact.map { [$0.id] } ?? [])
            _existingAttachments = State(initialValue: [])

        case .edit(let update):
            _selectedPartnerID = State(initialValue: update.partner?.id)
            _draft = State(initialValue: PartnerUpdateDraft(update: update))
            _includeFollowUp = State(initialValue: update.followUpDate != nil)
            _followUpDatePickerValue = State(initialValue: update.followUpDate ?? defaultFollowUp)
            _selectedParticipantIDs = State(initialValue: Set((update.participants ?? []).map(\.id)))
            _existingAttachments = State(initialValue: update.sortedAttachments)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if case .quickCreate = mode {
                    Section("Partner") {
                        Picker("Partner", selection: $selectedPartnerID) {
                            ForEach(availablePartners) { partner in
                                Text(partner.name).tag(Optional(partner.id))
                            }
                        }
                        .onChange(of: selectedPartnerID) { _, _ in
                            if let primary = activePartner?.primaryContact {
                                selectedParticipantIDs = [primary.id]
                            } else {
                                selectedParticipantIDs = []
                            }
                        }
                    }
                }

                Section("Interaction") {
                    Picker("Type", selection: $draft.interactionType) {
                        ForEach(InteractionType.allCases) { type in
                            Label(type.displayName, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }

                    DatePicker("Date & Time", selection: $draft.occurredAt)

                    Picker("Outcome / Sentiment", selection: $draft.sentiment) {
                        ForEach(UpdateSentiment.allCases) { sentiment in
                            Label(sentiment.displayName, systemImage: sentiment.systemImage)
                                .tag(sentiment)
                        }
                    }
                }

                if let partner = activePartner, !partner.sortedContacts.isEmpty {
                    Section("Participants") {
                        WrappingChipLayout(spacing: 8) {
                            ForEach(partner.sortedContacts) { contact in
                                let isSelected = selectedParticipantIDs.contains(contact.id)
                                Button {
                                    if isSelected {
                                        selectedParticipantIDs.remove(contact.id)
                                    } else {
                                        selectedParticipantIDs.insert(contact.id)
                                    }
                                } label: {
                                    Label(
                                        contact.fullName,
                                        systemImage: isSelected ? "checkmark.circle.fill" : "circle"
                                    )
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .foregroundStyle(isSelected ? Color.white : Color.primary)
                                    .background(
                                        isSelected ? Color.accentColor : Color.secondary.opacity(0.14),
                                        in: Capsule()
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Conversation Notes") {
                    TextField("Headline (optional)", text: $draft.title)
                    TextField("Summary, takeaways, and key context...", text: $draft.notes, axis: .vertical)
                        .lineLimit(4...10)
                }

                Section("Next Step & Follow-up") {
                    TextField("Next action (optional)", text: $draft.nextStep)
                    Toggle("Schedule Follow-up Date", isOn: $includeFollowUp)
                    if includeFollowUp {
                        DatePicker(
                            "Follow-up Date",
                            selection: $followUpDatePickerValue,
                            displayedComponents: [.date]
                        )
                        if case .edit = mode {
                            Toggle("Completed", isOn: $draft.isFollowUpCompleted)
                        }
                    }
                }

                Section("Attachments") {
                    HStack(spacing: 12) {
                        PhotosPicker(
                            selection: $selectedPhotoItems,
                            maxSelectionCount: 5,
                            matching: .images
                        ) {
                            Label("Add Photos", systemImage: "photo.on.rectangle")
                        }
                        .buttonStyle(.bordered)

                        Button {
                            isShowingFileImporter = true
                        } label: {
                            Label("Add Files / PDF", systemImage: "doc.badge.plus")
                        }
                        .buttonStyle(.bordered)
                    }

                    ForEach(visibleExistingAttachments) { attachment in
                        HStack {
                            Image(systemName: attachment.systemImage)
                                .foregroundStyle(Color.accentColor)
                            VStack(alignment: .leading) {
                                Text(attachment.filename).lineLimit(1)
                                Text(attachment.formattedByteCount)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                removedAttachmentIDs.insert(attachment.id)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }

                    ForEach(pendingAttachments) { attachment in
                        HStack {
                            Image(systemName: attachment.isImage ? "photo" : "paperclip")
                                .foregroundStyle(Color.accentColor)
                            VStack(alignment: .leading) {
                                Text(attachment.filename).lineLimit(1)
                                Text(attachment.formattedByteCount)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                pendingAttachments.removeAll { $0.id == attachment.id }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(mode.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(activePartner == nil)
                }
            }
            .onChange(of: selectedPhotoItems) { _, newItems in
                guard !newItems.isEmpty else { return }
                Task {
                    await importPhotos(newItems)
                }
            }
            .fileImporter(
                isPresented: $isShowingFileImporter,
                allowedContentTypes: [.pdf, .image, .plainText, .rtf, .spreadsheet, .presentation, .data],
                allowsMultipleSelection: true
            ) { result in
                handleFileImport(result)
            }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 580)
        #endif
    }

    private var visibleExistingAttachments: [UpdateAttachment] {
        existingAttachments.filter { !removedAttachmentIDs.contains($0.id) }
    }

    private func importPhotos(_ items: [PhotosPickerItem]) async {
        defer { selectedPhotoItems = [] }
        for (index, item) in items.enumerated() {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else { continue }
                let contentType = item.supportedContentTypes.first ?? .jpeg
                let ext = contentType.preferredFilenameExtension ?? "jpg"
                let filename = "Photo-\(Int(Date().timeIntervalSince1970))-\(index + 1).\(ext)"
                try appendAttachmentDraft(
                    AttachmentDraft(
                        filename: filename,
                        contentTypeIdentifier: contentType.identifier,
                        data: data
                    )
                )
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func handleFileImport(_ result: Result<[URL], any Error>) {
        switch result {
        case .success(let urls):
            for url in urls {
                let accessed = url.startAccessingSecurityScopedResource()
                defer {
                    if accessed { url.stopAccessingSecurityScopedResource() }
                }
                do {
                    let data = try Data(contentsOf: url)
                    let contentType = UTType(filenameExtension: url.pathExtension) ?? .data
                    try appendAttachmentDraft(
                        AttachmentDraft(
                            filename: url.lastPathComponent,
                            contentTypeIdentifier: contentType.identifier,
                            data: data
                        )
                    )
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }

    private func appendAttachmentDraft(_ attachment: AttachmentDraft) throws {
        guard attachment.byteCount <= UpdateAttachment.maxByteCount else {
            throw PartnerServiceError.attachmentTooLarge(
                filename: attachment.filename,
                maxBytes: UpdateAttachment.maxByteCount,
                actualBytes: attachment.byteCount
            )
        }
        pendingAttachments.append(attachment)
    }

    private func save() {
        guard let partner = activePartner else { return }

        var finalDraft = draft
        finalDraft.followUpDate = includeFollowUp ? followUpDatePickerValue : nil

        let chosenParticipants = partner.sortedContacts.filter { selectedParticipantIDs.contains($0.id) }
        let service = PartnerService(context: modelContext, syncCoordinator: syncCoordinator)

        do {
            switch mode {
            case .create, .quickCreate:
                try service.addUpdate(
                    finalDraft,
                    to: partner,
                    participants: chosenParticipants,
                    attachments: pendingAttachments
                )
            case .edit(let update):
                try service.updateEntry(
                    update,
                    with: finalDraft,
                    participants: chosenParticipants,
                    newAttachments: pendingAttachments,
                    removedAttachmentIDs: removedAttachmentIDs
                )
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
