import Foundation
import SwiftData
import Testing
import UniformTypeIdentifiers
@testable import Mentor360Core

@Suite("PartnerService Domain & Persistence Tests")
@MainActor
struct PartnerServiceTests {
    private func makeService() throws -> (ModelContainer, PartnerService) {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let service = PartnerService(context: container.mainContext)
        return (container, service)
    }

    @Test("Creating a partner trims whitespace and rejects blank names")
    func createPartnerValidation() throws {
        let (_, service) = try makeService()

        #expect(throws: PartnerServiceError.emptyPartnerName) {
            try service.createPartner(PartnerDraft(name: "   "))
        }

        let partner = try service.createPartner(
            PartnerDraft(
                name: "  Northstar Group  ",
                status: .inConversation,
                partnerType: .corporateEnterprise,
                priority: .high,
                websiteURLString: "northstar.example.com"
            )
        )

        #expect(partner.name == "Northstar Group")
        #expect(partner.status == .inConversation)
        #expect(partner.partnerType == .corporateEnterprise)
        #expect(partner.priority == .high)
        #expect(partner.websiteURL?.absoluteString == "https://northstar.example.com")
    }

    @Test("Adding contacts enforces a single primary contact per partner")
    func singlePrimaryContactInvariant() throws {
        let (_, service) = try makeService()
        let partner = try service.createPartner(PartnerDraft(name: "Apex Collective"))

        let first = try service.addContact(
            ContactDraft(fullName: "Alice One", isPrimary: false),
            to: partner
        )
        #expect(first.isPrimary, "First contact should default to primary.")

        let second = try service.addContact(
            ContactDraft(fullName: "Bob Two", isPrimary: true),
            to: partner
        )
        #expect(second.isPrimary)
        #expect(!first.isPrimary, "Promoting a new primary contact must clear the previous primary.")

        try service.deleteContact(second)
        #expect(first.isPrimary, "Deleting the primary contact should promote a remaining contact.")
    }

    @Test("Partner updates maintain denormalized lastUpdateAt and earliest open nextFollowUpDate")
    func denormalizedDatesAndFollowUps() throws {
        let (_, service) = try makeService()
        let partner = try service.createPartner(PartnerDraft(name: "Thames Valley"))
        let now = Date()
        let calendar = Calendar.current

        let earlierFollowUp = calendar.date(byAdding: .day, value: 2, to: now)!
        let laterFollowUp = calendar.date(byAdding: .day, value: 10, to: now)!
        let earlierOccurred = calendar.date(byAdding: .day, value: -3, to: now)!
        let laterOccurred = calendar.date(byAdding: .day, value: -1, to: now)!

        let firstUpdate = try service.addUpdate(
            PartnerUpdateDraft(
                occurredAt: earlierOccurred,
                interactionType: .call,
                title: "Initial Discovery",
                notes: "Great call",
                nextStep: "Send deck",
                followUpDate: laterFollowUp
            ),
            to: partner
        )

        #expect(partner.lastUpdateAt == earlierOccurred)
        #expect(partner.nextFollowUpDate == laterFollowUp)
        #expect(partner.nextFollowUpSummary == "Send deck")

        let secondUpdate = try service.addUpdate(
            PartnerUpdateDraft(
                occurredAt: laterOccurred,
                interactionType: .meeting,
                title: "Commercial Review",
                notes: "Aligned on scope",
                nextStep: "Confirm pricing",
                followUpDate: earlierFollowUp
            ),
            to: partner
        )

        #expect(partner.lastUpdateAt == laterOccurred)
        #expect(partner.nextFollowUpDate == earlierFollowUp)
        #expect(partner.nextFollowUpSummary == "Confirm pricing")

        try service.completeNextFollowUp(for: partner)
        #expect(secondUpdate.isFollowUpCompleted)
        #expect(partner.nextFollowUpDate == laterFollowUp)
        #expect(partner.nextFollowUpSummary == "Send deck")

        try service.deleteUpdate(firstUpdate)
        #expect(partner.nextFollowUpDate == nil)
        #expect(partner.nextFollowUpSummary.isEmpty)
    }

    @Test("Attachments enforce the 25 MB size guardrail")
    func attachmentSizeGuardrail() throws {
        let (_, service) = try makeService()
        let partner = try service.createPartner(PartnerDraft(name: "PulseHR"))

        let validAttachment = AttachmentDraft(
            filename: "proposal.pdf",
            contentTypeIdentifier: UTType.pdf.identifier,
            data: Data(repeating: 0xAB, count: 1024)
        )
        let saved = try service.addUpdate(
            PartnerUpdateDraft(title: "Sent proposal", notes: "Attached PDF"),
            to: partner,
            attachments: [validAttachment]
        )
        #expect((saved.attachments ?? []).count == 1)
        #expect(saved.attachments?.first?.isPDF == true)

        let oversizedData = Data(count: Int(UpdateAttachment.maxByteCount) + 1)
        let oversized = AttachmentDraft(
            filename: "huge.bin",
            contentTypeIdentifier: UTType.data.identifier,
            data: oversizedData
        )

        #expect(throws: PartnerServiceError.attachmentTooLarge(
            filename: "huge.bin",
            maxBytes: UpdateAttachment.maxByteCount,
            actualBytes: UpdateAttachment.maxByteCount + 1
        )) {
            try service.addUpdate(
                PartnerUpdateDraft(title: "Too large"),
                to: partner,
                attachments: [oversized]
            )
        }
    }

    @Test("Tags are deduplicated case-insensitively")
    func tagDeduplication() throws {
        let (container, service) = try makeService()

        let tagA = try service.findOrCreateTag(name: "Enterprise", colorToken: .purple)
        let tagB = try service.findOrCreateTag(name: "  enterprise ", colorToken: .blue)
        #expect(tagA.id == tagB.id)

        // Simulate duplicate tags imported from an external source
        let duplicate = PartnerTag(name: "ENTERPRISE", colorToken: .orange)
        container.mainContext.insert(duplicate)
        let partner = try service.createPartner(PartnerDraft(name: "Demo Corp"), tags: [duplicate])
        try container.mainContext.save()

        try service.deduplicateTags()

        let remainingTags = try container.mainContext.fetch(FetchDescriptor<PartnerTag>())
        #expect(remainingTags.count == 1)
        #expect(partner.tags?.contains(where: { $0.id == tagA.id }) == true)
    }

    @Test("PartnerService emits SyncCoordinator events for remote Django hooks")
    func syncCoordinatorEmitsMutationEvents() throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let coordinator = SyncCoordinator()
        let service = PartnerService(context: container.mainContext, syncCoordinator: coordinator)

        let partner = try service.createPartner(PartnerDraft(name: "Northstar"))
        let contact = try service.addContact(ContactDraft(fullName: "Claire"), to: partner)
        let update = try service.addUpdate(
            PartnerUpdateDraft(title: "Kickoff", notes: "Initial sync"),
            to: partner,
            participants: [contact]
        )
        try service.setPartnerStatus(partner, to: .active)

        #expect(coordinator.emittedEventCount == 4)
        #expect(coordinator.recentEvents == [
            .partnerCreated(id: partner.id),
            .contactCreated(id: contact.id, partnerID: partner.id),
            .updateCreated(id: update.id, partnerID: partner.id),
            .partnerUpdated(id: partner.id)
        ])
    }
}
