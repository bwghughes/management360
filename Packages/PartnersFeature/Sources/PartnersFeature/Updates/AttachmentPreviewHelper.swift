import Foundation
import Mentor360Core
import SwiftUI
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Cross-platform helpers for rendering image thumbnails and staging temporary files for QuickLook.
enum AttachmentPreviewHelper {
    static func swiftUIImage(from data: Data?) -> Image? {
        guard let data else { return nil }
        #if canImport(UIKit)
        guard let uiImage = UIImage(data: data) else { return nil }
        return Image(uiImage: uiImage)
        #elseif canImport(AppKit)
        guard let nsImage = NSImage(data: data) else { return nil }
        return Image(nsImage: nsImage)
        #else
        return nil
        #endif
    }

    /// Writes attachment data to a deterministic temp file URL suitable for `.quickLookPreview`.
    static func writePreviewFile(for attachment: UpdateAttachment) throws -> URL? {
        guard let data = attachment.data else { return nil }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("Mentor360QuickLook", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let sanitized = sanitizeFilename(
            attachment.filename,
            fallbackExtension: attachment.contentType.preferredFilenameExtension
        )
        let targetURL = directory.appendingPathComponent("\(attachment.id.uuidString)-\(sanitized)")
        try data.write(to: targetURL, options: .atomic)
        return targetURL
    }

    private static func sanitizeFilename(_ raw: String, fallbackExtension: String?) -> String {
        let base = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let name = base.isEmpty ? "Attachment" : base
        if (name as NSString).pathExtension.isEmpty, let ext = fallbackExtension, !ext.isEmpty {
            return "\(name).\(ext)"
        }
        return name
    }
}
