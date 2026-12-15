import Foundation
import SwiftData

/// Chronological conversation, touchpoint, or note logged against a `Partner`.
@Model
public final class PartnerUpdate {
    public var id: UUID = UUID()
    public var occurredAt: Date = Date()
    public var interactionTypeRaw: String = InteractionType.note.rawValue
    public var title: String = ""
    public var notes: String = ""
    public var sentimentRaw: String = UpdateSentiment.unspecified.rawValue

    public var nextStep: String = ""
    public var followUpDate: Date? = nil
    public var isFollowUpCompleted: Bool = false

    public var createdByIdentifier: String = ""
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public var partner: Partner? = nil

    @Relationship(deleteRule: .nullify, inverse: \Contact.updates)
    public var participants: [Contact]? = []

    @Relationship(deleteRule: .cascade, inverse: \UpdateAttachment.update)
    public var attachments: [UpdateAttachment]? = []

    public init(
        id: UUID = UUID(),
        occurredAt: Date = Date(),
        interactionType: InteractionType = .note,
        title: String = "",
        notes: String = "",
        sentiment: UpdateSentiment = .unspecified,
        nextStep: String = "",
        followUpDate: Date? = nil,
        isFollowUpCompleted: Bool = false,
        createdByIdentifier: String = "",
        partner: Partner? = nil,
        participants: [Contact] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.occurredAt = occurredAt
        self.interactionTypeRaw = interactionType.rawValue
        self.title = title
        self.notes = notes
        self.sentimentRaw = sentiment.rawValue
        self.nextStep = nextStep
        self.followUpDate = followUpDate
        self.isFollowUpCompleted = isFollowUpCompleted
        self.createdByIdentifier = createdByIdentifier
        self.partner = partner
        self.participants = participants
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var interactionType: InteractionType {
        get { InteractionType(rawValue: interactionTypeRaw) ?? .note }
        set { interactionTypeRaw = newValue.rawValue }
    }

    public var sentiment: UpdateSentiment {
        get { UpdateSentiment(rawValue: sentimentRaw) ?? .unspecified }
        set { sentimentRaw = newValue.rawValue }
    }

    public var sortedParticipants: [Contact] {
        (participants ?? []).sorted {
            $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending
        }
    }

    public var sortedAttachments: [UpdateAttachment] {
        (attachments ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    public var hasOpenFollowUp: Bool {
        followUpDate != nil && !isFollowUpCompleted
    }

    /// Headline shown in compact cards and timelines.
    public var displayTitle: String {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedTitle.isEmpty {
            return trimmedTitle
        }
        return interactionType.displayName
    }
}
