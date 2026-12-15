import Contacts
import Foundation
import Mentor360Core
import SwiftUI

#if os(iOS)
import ContactsUI
#endif

/// Maps an Apple `CNContact` into a Mentor 360 `ContactDraft`.
enum AppleContactMapper {
    static func makeDraft(from cnContact: CNContact) -> ContactDraft {
        let fullName = CNContactFormatter.string(from: cnContact, style: .fullName)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName: String
        if let fullName, !fullName.isEmpty {
            resolvedName = fullName
        } else if !cnContact.organizationName.isEmpty {
            resolvedName = cnContact.organizationName
        } else {
            resolvedName = cnContact.emailAddresses.first.map { String($0.value) } ?? "Imported Contact"
        }

        let email = cnContact.emailAddresses.first.map { String($0.value) } ?? ""
        let phone = cnContact.phoneNumbers.first?.value.stringValue ?? ""

        let linkedInFromSocial = cnContact.socialProfiles
            .first(where: { $0.value.service.localizedCaseInsensitiveContains("linkedin") })?
            .value.urlString

        let linkedInFromURLs = cnContact.urlAddresses
            .map { String($0.value) }
            .first(where: { $0.localizedCaseInsensitiveContains("linkedin.com") })

        return ContactDraft(
            fullName: resolvedName,
            roleTitle: cnContact.jobTitle,
            email: email,
            phone: phone,
            linkedInURLString: linkedInFromSocial ?? linkedInFromURLs ?? "",
            isPrimary: false,
            notes: "",
            appleContactIdentifier: cnContact.identifier
        )
    }
}

#if os(iOS)
/// Wraps `CNContactPickerViewController` so iOS users can import a contact
/// without granting full contacts library access.
struct AppleContactsPickerSheet: UIViewControllerRepresentable {
    let onSelect: (ContactDraft) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect, onCancel: onCancel)
    }

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: CNContactPickerViewController, context: Context) {}

    final class Coordinator: NSObject, CNContactPickerDelegate {
        let onSelect: (ContactDraft) -> Void
        let onCancel: () -> Void

        init(onSelect: @escaping (ContactDraft) -> Void, onCancel: @escaping () -> Void) {
            self.onSelect = onSelect
            self.onCancel = onCancel
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            onSelect(AppleContactMapper.makeDraft(from: contact))
        }

        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
            onCancel()
        }
    }
}

#elseif os(macOS)
/// Searchable Apple Contacts importer backed by `CNContactStore` for macOS SwiftUI sheets.
struct AppleContactsPickerSheet: View {
    let onSelect: (ContactDraft) -> Void
    let onCancel: () -> Void

    @State private var searchText = ""
    @State private var contacts: [ContactDraft] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private var filteredContacts: [ContactDraft] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return contacts }
        return contacts.filter { draft in
            draft.fullName.localizedCaseInsensitiveContains(query)
                || draft.email.localizedCaseInsensitiveContains(query)
                || draft.roleTitle.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading Apple Contacts...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let errorMessage {
                    ContentUnavailableView(
                        "Contacts Access Needed",
                        systemImage: "person.crop.circle.badge.exclamationmark",
                        description: Text(errorMessage)
                    )
                } else if filteredContacts.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    List(filteredContacts, id: \.appleContactIdentifier) { draft in
                        Button {
                            onSelect(draft)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(draft.fullName)
                                    .font(.headline)
                                HStack(spacing: 8) {
                                    if !draft.roleTitle.isEmpty {
                                        Text(draft.roleTitle)
                                    }
                                    if !draft.email.isEmpty {
                                        Text(draft.email)
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("Import from Apple Contacts")
            .searchable(text: $searchText, prompt: "Search name, title, or email")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
            }
            .task {
                await loadContacts()
            }
        }
        .frame(minWidth: 420, minHeight: 480)
    }

    private func loadContacts() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let loaded = try await Task.detached(priority: .userInitiated) { () throws -> [ContactDraft] in
                let store = CNContactStore()
                let granted = try await store.requestAccess(for: .contacts)
                guard granted else {
                    throw ContactsImportError.permissionDenied
                }

                let keys: [any CNKeyDescriptor] = [
                    CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
                    CNContactIdentifierKey as any CNKeyDescriptor,
                    CNContactOrganizationNameKey as any CNKeyDescriptor,
                    CNContactJobTitleKey as any CNKeyDescriptor,
                    CNContactEmailAddressesKey as any CNKeyDescriptor,
                    CNContactPhoneNumbersKey as any CNKeyDescriptor,
                    CNContactSocialProfilesKey as any CNKeyDescriptor,
                    CNContactUrlAddressesKey as any CNKeyDescriptor
                ]
                let request = CNContactFetchRequest(keysToFetch: keys)
                request.sortOrder = .givenName

                var drafts: [ContactDraft] = []
                try store.enumerateContacts(with: request) { cnContact, _ in
                    drafts.append(AppleContactMapper.makeDraft(from: cnContact))
                }
                return drafts
            }.value
            contacts = loaded
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private enum ContactsImportError: LocalizedError {
        case permissionDenied

        var errorDescription: String? {
            "Allow Mentor 360 to access Apple Contacts in System Settings > Privacy & Security > Contacts."
        }
    }
}
#endif
