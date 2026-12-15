import Foundation
import SwiftData
import UniformTypeIdentifiers

public enum PartnerServiceError: LocalizedError, Sendable, Equatable {
    case emptyPartnerName
    case emptyContactName
    case emptyTagName
    case emptyUpdateContent
    case attachmentTooLarge(filename: String, maxBytes: Int64, actualBytes: Int64)

    public var errorDescription: String? {
        switch self {
        case .emptyPartnerName:
            return "Partner name cannot be empty."
        case .emptyContactName:
            return "Contact name cannot be empty."
        case .emptyTagName:
            return "Tag name cannot be empty."
        case .emptyUpdateContent:
            return "Add a headline, note, or next step before saving the update."
        case .attachmentTooLarge(let filename, let maxBytes, let actualBytes):
            let maxLabel = ByteCountFormatter.string(fromByteCount: maxBytes, countStyle: .file)
            let actualLabel = ByteCountFormatter.string(fromByteCount: actualBytes, countStyle: .file)
            return "\(filename) is \(actualLabel), which exceeds the \(maxLabel) attachment size limit."
        }
    }
}

public struct PartnerDraft: Sendable, Equatable {
    public var name: String
    public var status: PartnerStatus
    public var partnerType: PartnerType
    public var priority: PartnerPriority
    public var websiteURLString: String
    public var location: String
    public var overviewNotes: String

    public init(
        name: String = "",
        status: PartnerStatus = .lead,
        partnerType: PartnerType = .referralChannel,
        priority: PartnerPriority = .medium,
        websiteURLString: String = "",
        location: String = "",
        overviewNotes: String = ""
    ) {
        self.name = name
        self.status = status
        self.partnerType = partnerType
        self.priority = priority
        self.websiteURLString = websiteURLString
        self.location = location
        self.overviewNotes = overviewNotes
    }

    public init(partner: Partner) {
        self.name = partner.name
        self.status = partner.status
        self.partnerType = partner.partnerType
        self.priority = partner.priority
        self.websiteURLString = partner.websiteURLString
        self.location = partner.location
        self.overviewNotes = partner.overviewNotes
    }
}

public struct ContactDraft: Sendable, Equatable {
    public var fullName: String
    public var roleTitle: String
    public var email: String
    public var phone: String
    public var linkedInURLString: String
    public var isPrimary: Bool
    public var notes: String
    public var appleContactIdentifier: String?

    public init(
        fullName: String = "",
        roleTitle: String = "",
        email: String = "",
        phone: String = "",
        linkedInURLString: String = "",
        isPrimary: Bool = false,
        notes: String = "",
        appleContactIdentifier: String? = nil
    ) {
        self.fullName = fullName
        self.roleTitle = roleTitle
        self.email = email
        self.phone = phone
        self.linkedInURLString = linkedInURLString
        self.isPrimary = isPrimary
        self.notes = notes
        self.appleContactIdentifier = appleContactIdentifier
    }

    public init(contact: Contact) {
        self.fullName = contact.fullName
        self.roleTitle = contact.roleTitle
        self.email = contact.email
        self.phone = contact.phone
        self.linkedInURLString = contact.linkedInURLString
        self.isPrimary = contact.isPrimary
        self.notes = contact.notes
        self.appleContactIdentifier = contact.appleContactIdentifier
    }
}

public struct AttachmentDraft: Sendable, Identifiable, Equatable {
    public let id: UUID
    public var filename: String
    public var contentTypeIdentifier: String
    public var data: Data

    public init(
        id: UUID = UUID(),
        filename: String,
        contentTypeIdentifier: String = UTType.data.identifier,
        data: Data
    ) {
        self.id = id
        self.filename = filename
        self.contentTypeIdentifier = contentTypeIdentifier
        self.data = data
    }

    public var byteCount: Int64 {
        Int64(data.count)
    }

    public var contentType: UTType {
        UTType(contentTypeIdentifier) ?? .data
    }

    public var isImage: Bool {
        contentType.conforms(to: .image)
    }

    public var formattedByteCount: String {
        ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
    }
}

public struct PartnerUpdateDraft: Sendable, Equatable {
    public var occurredAt: Date
    public var interactionType: InteractionType
    public var title: String
    public var notes: String
    public var sentiment: UpdateSentiment
    public var nextStep: String
    public var followUpDate: Date?
    public var isFollowUpCompleted: Bool

    public init(
        occurredAt: Date = Date(),
        interactionType: InteractionType = .call,
        title: String = "",
        notes: String = "",
        sentiment: UpdateSentiment = .unspecified,
        nextStep: String = "",
        followUpDate: Date? = nil,
        isFollowUpCompleted: Bool = false
    ) {
        self.occurredAt = occurredAt
        self.interactionType = interactionType
        self.title = title
        self.notes = notes
        self.sentiment = sentiment
        self.nextStep = nextStep
        self.followUpDate = followUpDate
        self.isFollowUpCompleted = isFollowUpCompleted
    }

    public init(update: PartnerUpdate) {
        self.occurredAt = update.occurredAt
        self.interactionType = update.interactionType
        self.title = update.title
        self.notes = update.notes
        self.sentiment = update.sentiment
        self.nextStep = update.nextStep
        self.followUpDate = update.followUpDate
        self.isFollowUpCompleted = update.isFollowUpCompleted
    }
}

/// Domain service encapsulating all SwiftData write mutations and invariants for Mentor 360.
///
/// Isolating writes here enforces invariants (single primary contact, denormalized follow-up
/// and activity dates, attachment size limits, case-insensitive tag deduplication) and emits
/// typed `PartnerSyncEvent` hooks via `SyncCoordinator` so a remote Django backend can be
/// wired up without modifying SwiftUI views or SwiftData models.
@MainActor
public struct PartnerService {
    private let context: ModelContext
    private let syncCoordinator: SyncCoordinator?

    public init(context: ModelContext, syncCoordinator: SyncCoordinator? = nil) {
        self.context = context
        self.syncCoordinator = syncCoordinator
    }

    // MARK: - Partners

    @discardableResult
    public func createPartner(_ draft: PartnerDraft, tags: [PartnerTag] = []) throws -> Partner {
        let trimmedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw PartnerServiceError.emptyPartnerName }

        let now = Date()
        let partner = Partner(
            name: trimmedName,
            status: draft.status,
            partnerType: draft.partnerType,
            priority: draft.priority,
            websiteURLString: draft.websiteURLString.trimmingCharacters(in: .whitespacesAndNewlines),
            location: draft.location.trimmingCharacters(in: .whitespacesAndNewlines),
            overviewNotes: draft.overviewNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: now,
            updatedAt: now
        )
        partner.tags = tags
        context.insert(partner)
        try context.save()
        syncCoordinator?.emit(.partnerCreated(id: partner.id))
        return partner
    }

    public func updatePartner(_ partner: Partner, with draft: PartnerDraft, tags: [PartnerTag]? = nil) throws {
        let trimmedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw PartnerServiceError.emptyPartnerName }

        partner.name = trimmedName
        partner.status = draft.status
        partner.partnerType = draft.partnerType
        partner.priority = draft.priority
        partner.websiteURLString = draft.websiteURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        partner.location = draft.location.trimmingCharacters(in: .whitespacesAndNewlines)
        partner.overviewNotes = draft.overviewNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let tags {
            partner.tags = tags
        }
        partner.updatedAt = Date()
        try context.save()
        syncCoordinator?.emit(.partnerUpdated(id: partner.id))
    }

    public func setPartnerStatus(_ partner: Partner, to status: PartnerStatus) throws {
        partner.status = status
        partner.updatedAt = Date()
        try context.save()
        syncCoordinator?.emit(.partnerUpdated(id: partner.id))
    }

    public func setPartnerPriority(_ partner: Partner, to priority: PartnerPriority) throws {
        partner.priority = priority
        partner.updatedAt = Date()
        try context.save()
        syncCoordinator?.emit(.partnerUpdated(id: partner.id))
    }

    public func setArchived(_ partner: Partner, isArchived: Bool) throws {
        partner.isArchived = isArchived
        partner.updatedAt = Date()
        try context.save()
        syncCoordinator?.emit(.partnerUpdated(id: partner.id))
    }

    public func deletePartner(_ partner: Partner) throws {
        let partnerID = partner.id
        context.delete(partner)
        try context.save()
        syncCoordinator?.emit(.partnerDeleted(id: partnerID))
    }

    // MARK: - Contacts

    @discardableResult
    public func addContact(_ draft: ContactDraft, to partner: Partner) throws -> Contact {
        let trimmedName = draft.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw PartnerServiceError.emptyContactName }

        let now = Date()
        let existingContacts = partner.contacts ?? []
        let shouldBePrimary = draft.isPrimary || existingContacts.isEmpty

        if shouldBePrimary {
            for existing in existingContacts where existing.isPrimary {
                existing.isPrimary = false
                existing.updatedAt = now
            }
        }

        let contact = Contact(
            fullName: trimmedName,
            roleTitle: draft.roleTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            email: draft.email.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: draft.phone.trimmingCharacters(in: .whitespacesAndNewlines),
            linkedInURLString: draft.linkedInURLString.trimmingCharacters(in: .whitespacesAndNewlines),
            isPrimary: shouldBePrimary,
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            appleContactIdentifier: draft.appleContactIdentifier,
            partner: partner,
            createdAt: now,
            updatedAt: now
        )
        context.insert(contact)
        if partner.contacts == nil {
            partner.contacts = [contact]
        } else if !(partner.contacts?.contains(where: { $0.id == contact.id }) ?? false) {
            partner.contacts?.append(contact)
        }
        partner.updatedAt = now
        try context.save()
        syncCoordinator?.emit(.contactCreated(id: contact.id, partnerID: partner.id))
        return contact
    }

    public func updateContact(_ contact: Contact, with draft: ContactDraft) throws {
        let trimmedName = draft.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw PartnerServiceError.emptyContactName }

        let now = Date()
        if draft.isPrimary, let partner = contact.partner {
            for sibling in (partner.contacts ?? []) where sibling.id != contact.id && sibling.isPrimary {
                sibling.isPrimary = false
                sibling.updatedAt = now
            }
        }

        contact.fullName = trimmedName
        contact.roleTitle = draft.roleTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        contact.email = draft.email.trimmingCharacters(in: .whitespacesAndNewlines)
        contact.phone = draft.phone.trimmingCharacters(in: .whitespacesAndNewlines)
        contact.linkedInURLString = draft.linkedInURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        contact.isPrimary = draft.isPrimary
        contact.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let identifier = draft.appleContactIdentifier {
            contact.appleContactIdentifier = identifier
        }
        contact.updatedAt = now
        contact.partner?.updatedAt = now
        try context.save()
        if let partnerID = contact.partner?.id {
            syncCoordinator?.emit(.contactUpdated(id: contact.id, partnerID: partnerID))
        }
    }

    public func setPrimaryContact(_ contact: Contact) throws {
        let now = Date()
        if let partner = contact.partner {
            for sibling in (partner.contacts ?? []) {
                let targetPrimary = sibling.id == contact.id
                if sibling.isPrimary != targetPrimary {
                    sibling.isPrimary = targetPrimary
                    sibling.updatedAt = now
                }
            }
            partner.updatedAt = now
        } else {
            contact.isPrimary = true
            contact.updatedAt = now
        }
        try context.save()
        if let partnerID = contact.partner?.id {
            syncCoordinator?.emit(.contactUpdated(id: contact.id, partnerID: partnerID))
        }
    }

    public func deleteContact(_ contact: Contact) throws {
        let contactID = contact.id
        let parentPartner = contact.partner
        let parentPartnerID = parentPartner?.id
        let wasPrimary = contact.isPrimary
        context.delete(contact)

        if let parentPartner {
            if wasPrimary,
               let nextContact = (parentPartner.contacts ?? []).first(where: { $0.id != contactID }) {
                nextContact.isPrimary = true
                nextContact.updatedAt = Date()
            }
            parentPartner.updatedAt = Date()
        }
        try context.save()
        syncCoordinator?.emit(.contactDeleted(id: contactID, partnerID: parentPartnerID))
    }

    // MARK: - Partner Updates & Attachments

    @discardableResult
    public func addUpdate(
        _ draft: PartnerUpdateDraft,
        to partner: Partner,
        participants: [Contact] = [],
        attachments: [AttachmentDraft] = []
    ) throws -> PartnerUpdate {
        try validateUpdateDraft(draft, attachments: attachments)

        let now = Date()
        let update = PartnerUpdate(
            occurredAt: draft.occurredAt,
            interactionType: draft.interactionType,
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sentiment: draft.sentiment,
            nextStep: draft.nextStep.trimmingCharacters(in: .whitespacesAndNewlines),
            followUpDate: draft.followUpDate,
            isFollowUpCompleted: draft.followUpDate == nil ? false : draft.isFollowUpCompleted,
            partner: partner,
            participants: participants,
            createdAt: now,
            updatedAt: now
        )
        context.insert(update)

        for item in attachments {
            let attachment = UpdateAttachment(
                filename: item.filename,
                contentTypeIdentifier: item.contentTypeIdentifier,
                data: item.data,
                update: update,
                createdAt: now
            )
            context.insert(attachment)
            if update.attachments == nil {
                update.attachments = [attachment]
            } else {
                update.attachments?.append(attachment)
            }
        }

        if partner.updates == nil {
            partner.updates = [update]
        } else if !(partner.updates?.contains(where: { $0.id == update.id }) ?? false) {
            partner.updates?.append(update)
        }

        recomputeDerivedFields(for: partner, touchDate: now)
        try context.save()
        syncCoordinator?.emit(.updateCreated(id: update.id, partnerID: partner.id))
        return update
    }

    public func updateEntry(
        _ update: PartnerUpdate,
        with draft: PartnerUpdateDraft,
        participants: [Contact],
        newAttachments: [AttachmentDraft] = [],
        removedAttachmentIDs: Set<UUID> = []
    ) throws {
        try validateUpdateDraft(draft, attachments: newAttachments)

        let now = Date()
        update.occurredAt = draft.occurredAt
        update.interactionType = draft.interactionType
        update.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        update.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        update.sentiment = draft.sentiment
        update.nextStep = draft.nextStep.trimmingCharacters(in: .whitespacesAndNewlines)
        update.followUpDate = draft.followUpDate
        update.isFollowUpCompleted = draft.followUpDate == nil ? false : draft.isFollowUpCompleted
        update.participants = participants
        update.updatedAt = now

        if !removedAttachmentIDs.isEmpty {
            let toRemove = (update.attachments ?? []).filter { removedAttachmentIDs.contains($0.id) }
            for attachment in toRemove {
                context.delete(attachment)
            }
            update.attachments?.removeAll { removedAttachmentIDs.contains($0.id) }
        }

        for item in newAttachments {
            let attachment = UpdateAttachment(
                filename: item.filename,
                contentTypeIdentifier: item.contentTypeIdentifier,
                data: item.data,
                update: update,
                createdAt: now
            )
            context.insert(attachment)
            if update.attachments == nil {
                update.attachments = [attachment]
            } else {
                update.attachments?.append(attachment)
            }
        }

        if let partner = update.partner {
            recomputeDerivedFields(for: partner, touchDate: now)
        }
        try context.save()
        syncCoordinator?.emit(.updateUpdated(id: update.id, partnerID: update.partner?.id))
    }

    public func toggleFollowUpCompleted(for update: PartnerUpdate) throws {
        guard update.followUpDate != nil else { return }
        let now = Date()
        update.isFollowUpCompleted.toggle()
        update.updatedAt = now
        if let partner = update.partner {
            recomputeDerivedFields(for: partner, touchDate: now)
        }
        try context.save()
        syncCoordinator?.emit(.updateUpdated(id: update.id, partnerID: update.partner?.id))
    }

    /// Marks the partner's earliest open follow-up update as completed and refreshes denormalized dates.
    public func completeNextFollowUp(for partner: Partner) throws {
        let openUpdates = (partner.updates ?? [])
            .filter { $0.hasOpenFollowUp }
            .sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }

        guard let nextUpdate = openUpdates.first else { return }
        let now = Date()
        nextUpdate.isFollowUpCompleted = true
        nextUpdate.updatedAt = now
        recomputeDerivedFields(for: partner, touchDate: now)
        try context.save()
        syncCoordinator?.emit(.updateUpdated(id: nextUpdate.id, partnerID: partner.id))
    }

    public func deleteUpdate(_ update: PartnerUpdate) throws {
        let partner = update.partner
        let partnerID = partner?.id
        let deletedID = update.id
        context.delete(update)
        if let partner {
            partner.updates?.removeAll { $0.id == deletedID }
            recomputeDerivedFields(for: partner, touchDate: Date())
        }
        try context.save()
        syncCoordinator?.emit(.updateDeleted(id: deletedID, partnerID: partnerID))
    }

    /// Recalculates `lastUpdateAt`, `nextFollowUpDate`, and `nextFollowUpSummary` on a `Partner`.
    public func recomputeDerivedFields(for partner: Partner, touchDate: Date = Date()) {
        let updates = partner.updates ?? []

        partner.lastUpdateAt = updates.map(\.occurredAt).max()

        let nextOpen = updates
            .filter { $0.hasOpenFollowUp }
            .sorted { lhs, rhs in
                guard let lDate = lhs.followUpDate, let rDate = rhs.followUpDate else {
                    return lhs.followUpDate != nil
                }
                if lDate != rDate {
                    return lDate < rDate
                }
                return lhs.occurredAt > rhs.occurredAt
            }
            .first

        partner.nextFollowUpDate = nextOpen?.followUpDate
        if let nextOpen {
            let step = nextOpen.nextStep.trimmingCharacters(in: .whitespacesAndNewlines)
            partner.nextFollowUpSummary = step.isEmpty ? nextOpen.displayTitle : step
        } else {
            partner.nextFollowUpSummary = ""
        }
        partner.updatedAt = touchDate
    }

    // MARK: - Tags

    @discardableResult
    public func findOrCreateTag(name: String, colorToken: TagColorToken = .blue) throws -> PartnerTag {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw PartnerServiceError.emptyTagName }

        let normalized = PartnerTag.normalize(trimmed)
        let descriptor = FetchDescriptor<PartnerTag>(
            predicate: #Predicate { $0.normalizedName == normalized }
        )
        if let existing = try context.fetch(descriptor).first {
            return existing
        }

        let tag = PartnerTag(name: trimmed, colorToken: colorToken)
        context.insert(tag)
        try context.save()
        syncCoordinator?.emit(.tagUpserted(id: tag.id))
        return tag
    }

    public func updateTag(_ tag: PartnerTag, name: String, colorToken: TagColorToken) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw PartnerServiceError.emptyTagName }

        tag.name = trimmed
        tag.normalizedName = PartnerTag.normalize(trimmed)
        tag.colorToken = colorToken
        try context.save()
        syncCoordinator?.emit(.tagUpserted(id: tag.id))
        try deduplicateTags()
    }

    public func deleteTag(_ tag: PartnerTag) throws {
        let tagID = tag.id
        context.delete(tag)
        try context.save()
        syncCoordinator?.emit(.tagDeleted(id: tagID))
    }

    /// Merges duplicate tags with identical normalized names.
    public func deduplicateTags() throws {
        let allTags = try context.fetch(FetchDescriptor<PartnerTag>(sortBy: [SortDescriptor(\.createdAt)]))
        var canonicalByKey: [String: PartnerTag] = [:]
        var changed = false

        for tag in allTags {
            let key = PartnerTag.normalize(tag.name)
            if let canonical = canonicalByKey[key] {
                for partner in (tag.partners ?? []) {
                    if !(partner.tags?.contains(where: { $0.id == canonical.id }) ?? false) {
                        if partner.tags == nil {
                            partner.tags = [canonical]
                        } else {
                            partner.tags?.append(canonical)
                        }
                    }
                    partner.tags?.removeAll { $0.id == tag.id }
                }
                context.delete(tag)
                changed = true
            } else {
                if tag.normalizedName != key {
                    tag.normalizedName = key
                    changed = true
                }
                canonicalByKey[key] = tag
            }
        }

        if changed {
            try context.save()
        }
    }

    // MARK: - Validation

    private func validateUpdateDraft(_ draft: PartnerUpdateDraft, attachments: [AttachmentDraft]) throws {
        let hasText = !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.nextStep.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if !hasText && attachments.isEmpty {
            throw PartnerServiceError.emptyUpdateContent
        }

        for attachment in attachments {
            if attachment.byteCount > UpdateAttachment.maxByteCount {
                throw PartnerServiceError.attachmentTooLarge(
                    filename: attachment.filename,
                    maxBytes: UpdateAttachment.maxByteCount,
                    actualBytes: attachment.byteCount
                )
            }
        }
    }
}
