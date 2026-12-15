import Mentor360Core
import SwiftData
import SwiftUI

struct ContactEditorSheet: View {
    enum Mode {
        case create(partner: Partner, initialDraft: ContactDraft = ContactDraft())
        case edit(contact: Contact)

        var title: String {
            switch self {
            case .create: "New Contact"
            case .edit: "Edit Contact"
            }
        }
    }

    let mode: Mode

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(SyncCoordinator.self) private var syncCoordinator: SyncCoordinator?

    @State private var draft: ContactDraft
    @State private var errorMessage: String?

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .create(let partner, var initialDraft):
            if (partner.contacts ?? []).isEmpty {
                initialDraft.isPrimary = true
            }
            _draft = State(initialValue: initialDraft)
        case .edit(let contact):
            _draft = State(initialValue: ContactDraft(contact: contact))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("Full Name", text: $draft.fullName)
                    TextField("Role / Title", text: $draft.roleTitle)
                    Toggle("Primary Contact", isOn: $draft.isPrimary)
                }

                Section("Contact Details") {
                    emailField
                    phoneField
                    linkedInField
                }

                Section("Notes") {
                    TextField("Preferences, context, or introduction notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...6)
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
                        .disabled(draft.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 420)
        #endif
    }

    @ViewBuilder
    private var emailField: some View {
        let field = TextField("Email", text: $draft.email)
        #if os(iOS)
        field
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        #else
        field
        #endif
    }

    @ViewBuilder
    private var phoneField: some View {
        let field = TextField("Phone", text: $draft.phone)
        #if os(iOS)
        field.keyboardType(.phonePad)
        #else
        field
        #endif
    }

    @ViewBuilder
    private var linkedInField: some View {
        let field = TextField("LinkedIn or Profile URL", text: $draft.linkedInURLString)
        #if os(iOS)
        field
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        #else
        field
        #endif
    }

    private func save() {
        let service = PartnerService(context: modelContext, syncCoordinator: syncCoordinator)
        do {
            switch mode {
            case .create(let partner, _):
                try service.addContact(draft, to: partner)
            case .edit(let contact):
                try service.updateContact(contact, with: draft)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
