import Foundation
import SwiftData

/// Root aggregate representing a partner organization in Mentor 360.
///
/// Designed to satisfy SwiftData + CloudKit private sync rules (no unique constraints,
/// default values on all non-optional fields, optional relationships) while carrying
/// forward-compatible workspace metadata for future team sharing.
@Model
public final class Partner {
    public var id: UUID = UUID()
    public var name: String = ""
    public var statusRaw: String = PartnerStatus.lead.rawValue
    public var partnerTypeRaw: String = PartnerType.referralChannel.rawValue
    public var priorityRaw: String = PartnerPriority.medium.rawValue
    public var websiteURLString: String = ""
    public var location: String = ""
    public var overviewNotes: String = ""

    /// Denormalized from the earliest incomplete follow-up across `updates`
    /// for fast `#Predicate` filtering, sorting, and tvOS KPI aggregation.
    public var nextFollowUpDate: Date? = nil
    public var nextFollowUpSummary: String = ""

    /// Denormalized from the latest `occurredAt` across `updates`.
    public var lastUpdateAt: Date? = nil

    public var isArchived: Bool = false
    public var workspaceID: String = "personal"
    public var createdByIdentifier: String = ""
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \Contact.partner)
    public var contacts: [Contact]? = []

    @Relationship(deleteRule: .cascade, inverse: \PartnerUpdate.partner)
    public var updates: [PartnerUpdate]? = []

    @Relationship(deleteRule: .nullify, inverse: \PartnerTag.partners)
    public var tags: [PartnerTag]? = []

    public init(
        id: UUID = UUID(),
        name: String,
        status: PartnerStatus = .lead,
        partnerType: PartnerType = .referralChannel,
        priority: PartnerPriority = .medium,
        websiteURLString: String = "",
        location: String = "",
        overviewNotes: String = "",
        isArchived: Bool = false,
        workspaceID: String = "personal",
        createdByIdentifier: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.statusRaw = status.rawValue
        self.partnerTypeRaw = partnerType.rawValue
        self.priorityRaw = priority.rawValue
        self.websiteURLString = websiteURLString
        self.location = location
        self.overviewNotes = overviewNotes
        self.isArchived = isArchived
        self.workspaceID = workspaceID
        self.createdByIdentifier = createdByIdentifier
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var status: PartnerStatus {
        get { PartnerStatus(rawValue: statusRaw) ?? .lead }
        set { statusRaw = newValue.rawValue }
    }

    public var partnerType: PartnerType {
        get { PartnerType(rawValue: partnerTypeRaw) ?? .other }
        set { partnerTypeRaw = newValue.rawValue }
    }

    public var priority: PartnerPriority {
        get { PartnerPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    /// Normalized website URL, adding `https://` if the user entered a bare domain.
    public var websiteURL: URL? {
        let trimmed = websiteURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.contains("://") {
            return URL(string: trimmed)
        }
        return URL(string: "https://\(trimmed)")
    }

    public var sortedContacts: [Contact] {
        (contacts ?? []).sorted { lhs, rhs in
            if lhs.isPrimary != rhs.isPrimary {
                return lhs.isPrimary
            }
            return lhs.fullName.localizedCaseInsensitiveCompare(rhs.fullName) == .orderedAscending
        }
    }

    public var primaryContact: Contact? {
        sortedContacts.first(where: \.isPrimary) ?? sortedContacts.first
    }

    public var sortedUpdates: [PartnerUpdate] {
        (updates ?? []).sorted { lhs, rhs in
            if lhs.occurredAt != rhs.occurredAt {
                return lhs.occurredAt > rhs.occurredAt
            }
            return lhs.createdAt > rhs.createdAt
        }
    }

    public var sortedTags: [PartnerTag] {
        (tags ?? []).sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    /// The most recent activity date, falling back to `updatedAt` when no updates exist.
    public var effectiveActivityDate: Date {
        lastUpdateAt ?? updatedAt
    }

    /// Evaluates follow-up urgency relative to `referenceDate`.
    public func followUpUrgency(referenceDate: Date = Date(), calendar: Calendar = .current) -> FollowUpUrgency {
        guard let followUp = nextFollowUpDate else { return .none }
        let startOfToday = calendar.startOfDay(for: referenceDate)
        let startOfFollowUp = calendar.startOfDay(for: followUp)
        if startOfFollowUp < startOfToday {
            return .overdue
        }
        if let sevenDaysOut = calendar.date(byAdding: .day, value: 7, to: startOfToday),
           startOfFollowUp <= sevenDaysOut {
            return .upcomingSoon
        }
        return .scheduledLater
    }
}

/// Urgency bucket for a partner's next follow-up date.
public enum FollowUpUrgency: String, Sendable, Equatable {
    case overdue
    case upcomingSoon
    case scheduledLater
    case none

    public var needsAttention: Bool {
        self == .overdue || self == .upcomingSoon
    }
}
