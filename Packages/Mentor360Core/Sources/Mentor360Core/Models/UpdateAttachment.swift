import Foundation
import SwiftData
import UniformTypeIdentifiers

/// Binary attachment (image, PDF, document) stored via external storage to keep timeline queries lightweight.
@Model
public final class UpdateAttachment {
    /// Default 25 MB safety limit per attachment to keep local storage and future remote uploads responsive.
    public static let maxByteCount: Int64 = 25 * 1024 * 1024

    public var id: UUID = UUID()
    public var filename: String = ""
    public var contentTypeIdentifier: String = UTType.data.identifier
    public var byteCount: Int64 = 0

    @Attribute(.externalStorage)
    public var data: Data? = nil

    public var createdAt: Date = Date()

    public var update: PartnerUpdate? = nil

    public init(
        id: UUID = UUID(),
        filename: String,
        contentTypeIdentifier: String = UTType.data.identifier,
        data: Data? = nil,
        update: PartnerUpdate? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.filename = filename
        self.contentTypeIdentifier = contentTypeIdentifier
        self.data = data
        self.byteCount = Int64(data?.count ?? 0)
        self.update = update
        self.createdAt = createdAt
    }

    public var contentType: UTType {
        UTType(contentTypeIdentifier) ?? .data
    }

    public var isImage: Bool {
        contentType.conforms(to: .image)
    }

    public var isPDF: Bool {
        contentType.conforms(to: .pdf)
    }

    public var systemImage: String {
        if isImage {
            return "photo"
        }
        if isPDF {
            return "doc.richtext"
        }
        return "paperclip"
    }

    public var formattedByteCount: String {
        ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
    }
}
