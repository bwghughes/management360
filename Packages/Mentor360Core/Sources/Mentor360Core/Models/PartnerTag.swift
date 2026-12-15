import Foundation
import SwiftData

/// User-defined label for grouping partners across custom dimensions.
///
/// Deduplicated case-insensitively via `normalizedName` in `PartnerService` since
/// CloudKit does not permit `@Attribute(.unique)` constraints.
@Model
public final class PartnerTag {
    public var id: UUID = UUID()
    public var name: String = ""
    public var normalizedName: String = ""
    public var colorTokenRaw: String = TagColorToken.blue.rawValue
    public var createdAt: Date = Date()

    public var partners: [Partner]? = []

    public init(
        id: UUID = UUID(),
        name: String,
        colorToken: TagColorToken = .blue,
        createdAt: Date = Date()
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.id = id
        self.name = trimmed
        self.normalizedName = Self.normalize(trimmed)
        self.colorTokenRaw = colorToken.rawValue
        self.createdAt = createdAt
    }

    public var colorToken: TagColorToken {
        get { TagColorToken(rawValue: colorTokenRaw) ?? .blue }
        set { colorTokenRaw = newValue.rawValue }
    }

    public static func normalize(_ rawName: String) -> String {
        rawName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
