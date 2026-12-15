import Mentor360Core
import SwiftData
import SwiftUI

struct SettingsSheetView: View {
    let syncCoordinator: SyncCoordinator

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PartnerTag.name) private var tags: [PartnerTag]

    @State private var newTagName = ""
    @State private var newTagColor: TagColorToken = .blue
    @State private var statusMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Storage & Sync Hooks") {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: syncCoordinator.mode.systemImage)
                            .font(.title2)
                            .foregroundStyle(syncTintColor)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(syncCoordinator.mode.title)
                                .font(.headline)
                            Text(syncCoordinator.mode.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let lastSavedAt = syncCoordinator.lastSavedAt {
                                Text("Last local save: \(lastSavedAt.formatted(date: .abbreviated, time: .shortened)) · \(syncCoordinator.emittedEventCount) events dispatched")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }

                Section("Partner Tags") {
                    HStack(spacing: 8) {
                        TextField("New tag name", text: $newTagName)
                        Picker("Color", selection: $newTagColor) {
                            ForEach(TagColorToken.allCases) { token in
                                Text(token.displayName).tag(token)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: 110)

                        Button("Add", action: addTag)
                            .disabled(newTagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    if tags.isEmpty {
                        Text("No tags created yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(tags) { tag in
                            HStack {
                                TagChip(tag: tag)
                                Spacer()
                                Text("\((tag.partners ?? []).count) partners")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Button(role: .destructive) {
                                    deleteTag(tag)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }

                    if !tags.isEmpty {
                        Button("Merge Duplicate Tags", action: deduplicateTags)
                    }
                }

                #if DEBUG
                Section("Developer Tools") {
                    Button("Load Sample Mentor 360 Partners", action: seedSampleData)
                }
                #endif

                if let statusMessage {
                    Section {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 500)
        #endif
    }

    private var syncTintColor: Color {
        switch syncCoordinator.mode {
        case .localOnly: .blue
        case .remoteConnected: .green
        }
    }

    private func addTag() {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator)
                .findOrCreateTag(name: newTagName, colorToken: newTagColor)
            newTagName = ""
            statusMessage = "Tag saved."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func deleteTag(_ tag: PartnerTag) {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator)
                .deleteTag(tag)
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func deduplicateTags() {
        do {
            try PartnerService(context: modelContext, syncCoordinator: syncCoordinator)
                .deduplicateTags()
            statusMessage = "Checked and merged any duplicate tags."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    #if DEBUG
    private func seedSampleData() {
        do {
            try SampleDataSeeder.seedSamplePartners(in: modelContext)
            statusMessage = "Loaded sample Mentor 360 partners."
        } catch {
            statusMessage = error.localizedDescription
        }
    }
    #endif
}
