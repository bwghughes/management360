import Foundation
import SwiftData

/// A person affiliated with a single `Partner` organization.
@Model
public final class Contact {
    public var id: UUID = UUID()
    public var fullName: String = ""
    public var roleTitle: String = ""
    public var email: String = ""
    public var phone: String = ""
    public var linkedInURLString: String = ""
    public var isPrimary: Bool = false
    public var notes: String = ""

    /// Stores the `CNContact.identifier` when imported from Apple Contacts.
    public var appleContactIdentifier: String? = nil

    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public var partner: Partner? = nil
    public var updates: [PartnerUpdate]? = []

    public init(
        id: UUID = UUID(),
        fullName: String,
        roleTitle: String = "",
        email: String = "",
        phone: String = "",
        linkedInURLString: String = "",
        isPrimary: Bool = false,
        notes: String = "",
        appleContactIdentifier: String? = nil,
        partner: Partner? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.fullName = fullName
        self.roleTitle = roleTitle
        self.email = email
        self.phone = phone
        self.linkedInURLString = linkedInURLString
        self.isPrimary = isPrimary
        self.notes = notes
        self.appleContactIdentifier = appleContactIdentifier
        self.partner = partner
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var linkedInURL: URL? {
        let trimmed = linkedInURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.contains("://") {
            return URL(string: trimmed)
        }
        return URL(string: "https://\(trimmed)")
    }

    public var emailURL: URL? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return URL(string: "mailto:\(trimmed)")
    }

    public var phoneURL: URL? {
        let cleaned = cleanedPhoneDigits
        guard !cleaned.isEmpty else { return nil }
        return URL(string: "tel:\(cleaned)")
    }

    public var smsURL: URL? {
        let cleaned = cleanedPhoneDigits
        guard !cleaned.isEmpty else { return nil }
        return URL(string: "sms:\(cleaned)")
    }

    public var initials: String {
        let components = fullName
            .split(whereSeparator: \.isWhitespace)
            .prefix(2)
        let letters = components.compactMap(\.first).map(String.init).joined()
        return letters.isEmpty ? "?" : letters.uppercased()
    }

    private var cleanedPhoneDigits: String {
        let allowed = CharacterSet(charactersIn: "+0123456789")
        return String(phone.unicodeScalars.filter { allowed.contains($0) })
    }
}
