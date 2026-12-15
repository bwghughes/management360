import Mentor360Core
import SwiftData
import SwiftUI

struct PartnerEditorSheet: View {
    enum Mode {
        case create
        case edit(partner: Partner)

        var title: String {
            switch self {
            case .create: "New Partner"
            case .edit: "Edit Partner"
            }
        }
    }

    let mode: Mode
    var onCreated: ((Partner) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(SyncCoordinator.self) private var syncCoordinator: SyncCoordinator?
    @Query(sort: \PartnerTag.name) private var allTags: [PartnerTag]

    @State private var draft: PartnerDraft
    @State private var selectedTagIDs: Set<UUID>
    @State private var newTagName = ""
    @State private var newTagColor: TagColorToken = .blue
    @State private var errorMessage: String?

    init(mode: Mode, onCreated: ((Partner) -> Void)? = nil) {
        self.mode = mode
        self.onCreated = onCreated
        switch mode {
        case .create:
            _draft = State(initialValue: PartnerDraft())
            _selectedTagIDs = State(initialValue: [])
        case .edit(let partner):
            _draft = State(initialValue: PartnerDraft(partner: partner))
            _selectedTagIDs = State(initialValue: Set((partner.tags ?? []).map(\.id)))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Organization") {
                    TextField("Partner Name", text: $draft.name)

                    Picker("Status", selection: $draft.status) {
                        ForEach(PartnerStatus.allCases) { status in
                            Label(status.displayName, systemImage: status.systemImage)
                                .tag(status)
                        }
                    }

                    Picker("Partner Type", selection: $draft.partnerType) {
                        ForEach(PartnerType.allCases) { type in
                            Label(type.displayName, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }

                    Picker("Priority", selection: $draft.priority) {
                        ForEach(PartnerPriority.allCases) { priority in
                            Text(priority.displayName).tag(priority)
                        }
                    }
                }

                Section("Details") {
                    websiteField
                    TextField("Location (e.g. London, UK)", text: $draft.location)
                    TextField("Overview & strategic fit", text: $draft.overviewNotes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Tags") {
                    if !allTags.isEmpty {
                        WrappingChipLayout(spacing: 6) {
                            ForEach(allTags) { tag in
                                let isSelected = selectedTagIDs.contains(tag.id)
                                Button {
                                    if isSelected {
                                        selectedTagIDs.remove(tag.id)
                                    } else {
                                        selectedTagIDs.insert(tag.id)
                                    }
                                } label: {
                                    TagChip(tag: tag, isSelected: isSelected)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    HStack(spacing: 8) {
                        TextField("Add new tag", text: $newTagName)
                        Picker("Color", selection: $newTagColor) {
                            ForEach(TagColorToken.allCases) { token in
                                Text(token.displayName).tag(token)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: 110)

                        Button("Add", action: addInlineTag)
                            .disabled(newTagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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
                        .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 520)
        #endif
    }

    @ViewBuilder
    private var websiteField: some View {
        let field = TextField("Website URL", text: $draft.websiteURLString)
        #if os(iOS)
        field
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        #else
        field
        #endif
    }

    private func addInlineTag() {
        let service = PartnerService(context: modelContext, syncCoordinator: syncCoordinator)
        do {
            let tag = try service.findOrCreateTag(name: newTagName, colorToken: newTagColor)
            selectedTagIDs.insert(tag.id)
            newTagName = ""
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save() {
        let service = PartnerService(context: modelContext, syncCoordinator: syncCoordinator)
        let chosenTags = allTags.filter { selectedTagIDs.contains($0.id) }
        do {
            switch mode {
            case .create:
                let created = try service.createPartner(draft, tags: chosenTags)
                onCreated?(created)
            case .edit(let partner):
                try service.updatePartner(partner, with: draft, tags: chosenTags)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
