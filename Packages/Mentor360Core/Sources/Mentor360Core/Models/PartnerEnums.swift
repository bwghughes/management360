import Foundation

/// Curated relationship stage for a Mentor 360 partner organization.
public enum PartnerStatus: String, CaseIterable, Codable, Sendable, Identifiable {
    case lead
    case inConversation
    case negotiating
    case active
    case paused
    case closed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .lead: "Lead"
        case .inConversation: "In Conversation"
        case .negotiating: "Negotiating"
        case .active: "Active"
        case .paused: "Paused"
        case .closed: "Closed"
        }
    }

    public var systemImage: String {
        switch self {
        case .lead: "sparkle"
        case .inConversation: "bubble.left.and.bubble.right"
        case .negotiating: "doc.text.magnifyingglass"
        case .active: "checkmark.seal.fill"
        case .paused: "pause.circle"
        case .closed: "xmark.circle"
        }
    }

    /// Sort rank ordered from earliest active pipeline stage through closed.
    public var sortOrder: Int {
        switch self {
        case .active: 0
        case .negotiating: 1
        case .inConversation: 2
        case .lead: 3
        case .paused: 4
        case .closed: 5
        }
    }

    /// Whether this stage represents an active pre-partnership pipeline discussion.
    public var isInPipeline: Bool {
        switch self {
        case .lead, .inConversation, .negotiating: true
        case .active, .paused, .closed: false
        }
    }
}

/// Curated partner category tailored to Mentor 360.
public enum PartnerType: String, CaseIterable, Codable, Sendable, Identifiable {
    case referralChannel
    case corporateEnterprise
    case communityAssociation
    case technologyPlatform
    case academicEducation
    case deliveryCoaching
    case investorAdvisor
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .referralChannel: "Referral / Channel"
        case .corporateEnterprise: "Corporate / Enterprise"
        case .communityAssociation: "Community / Association"
        case .technologyPlatform: "Technology / Platform"
        case .academicEducation: "Academic / Education"
        case .deliveryCoaching: "Delivery / Coaching"
        case .investorAdvisor: "Investor / Advisor"
        case .other: "Other"
        }
    }

    public var systemImage: String {
        switch self {
        case .referralChannel: "arrow.triangle.branch"
        case .corporateEnterprise: "building.2"
        case .communityAssociation: "person.3"
        case .technologyPlatform: "cpu"
        case .academicEducation: "graduationcap"
        case .deliveryCoaching: "figure.mind.and.body"
        case .investorAdvisor: "chart.line.uptrend.xyaxis"
        case .other: "square.grid.2x2"
        }
    }
}

/// Strategic priority tier for a partner.
public enum PartnerPriority: String, CaseIterable, Codable, Sendable, Identifiable {
    case high
    case medium
    case low

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .high: "High"
        case .medium: "Medium"
        case .low: "Low"
        }
    }

    /// Lower value sorts higher in priority order.
    public var sortOrder: Int {
        switch self {
        case .high: 0
        case .medium: 1
        case .low: 2
        }
    }
}

/// Channel or interaction format for a logged partner update.
public enum InteractionType: String, CaseIterable, Codable, Sendable, Identifiable {
    case call
    case meeting
    case email
    case message
    case note

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .call: "Call"
        case .meeting: "Meeting"
        case .email: "Email"
        case .message: "Message"
        case .note: "Note"
        }
    }

    public var systemImage: String {
        switch self {
        case .call: "phone.fill"
        case .meeting: "person.2.fill"
        case .email: "envelope.fill"
        case .message: "message.fill"
        case .note: "note.text"
        }
    }
}

/// Qualitative outcome / sentiment indicator on a partner update.
public enum UpdateSentiment: String, CaseIterable, Codable, Sendable, Identifiable {
    case positive
    case neutral
    case blocked
    case unspecified

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .positive: "Positive"
        case .neutral: "Neutral"
        case .blocked: "Blocked"
        case .unspecified: "None"
        }
    }

    public var systemImage: String {
        switch self {
        case .positive: "hand.thumbsup.fill"
        case .neutral: "minus.circle.fill"
        case .blocked: "exclamationmark.triangle.fill"
        case .unspecified: "circle.dashed"
        }
    }
}

/// Semantic color token stored by raw string on `PartnerTag` for cross-platform consistency.
public enum TagColorToken: String, CaseIterable, Codable, Sendable, Identifiable {
    case blue
    case teal
    case green
    case orange
    case red
    case purple
    case pink
    case indigo
    case slate

    public var id: String { rawValue }

    public var displayName: String {
        rawValue.capitalized
    }

    public var hex: String {
        switch self {
        case .blue: "#2563EB"
        case .teal: "#0D9488"
        case .green: "#16A34A"
        case .orange: "#EA580C"
        case .red: "#DC2626"
        case .purple: "#7C3AED"
        case .pink: "#DB2777"
        case .indigo: "#4F46E5"
        case .slate: "#475569"
        }
    }
}
