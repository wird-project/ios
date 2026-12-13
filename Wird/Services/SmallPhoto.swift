import ImageIO
import os
import PhotosUI
import SwiftUI

/// A photo as it is taken in: upright, and at most 2048 pixels on its longer side.
nonisolated struct SmallPhoto {
    let image: UIImage
    let data: Data

    private static let longest = 2048

    /// Away from the main thread, and without opening the whole of a large photo.
    @concurrent static func made(of data: Data) async -> SmallPhoto? {
        SmallPhoto(data)
    }

    private init?(_ whole: Data) {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Self.longest,
        ]
        guard let source = CGImageSourceCreateWithData(whole as CFData, nil),
              let small = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let jpeg = UIImage(cgImage: small).jpegData(compressionQuality: 0.85)
        else { return nil }
        (image, data) = (UIImage(cgImage: small), jpeg)
    }

    /// What the reader picked in Photos.
    static func picked(_ item: PhotosPickerItem) async -> Data? {
        do {
            return try await item.loadTransferable(type: Data.self)
        } catch {
            Logger.app.error("A picked photo could not be read: \(error.kind, privacy: .public)")
            return nil
        }
    }

    /// Reads a file the reader chose.
    @concurrent static func file(at url: URL) async -> Data? {
        guard url.startAccessingSecurityScopedResource() else {
            Logger.app.error("A chosen file may not be opened")
            return nil
        }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            return try Data(contentsOf: url)
        } catch {
            Logger.app.error("A chosen file could not be read: \(error.kind, privacy: .public)")
            return nil
        }
    }

    /// What the camera took.
    @concurrent static func taken(_ image: UIImage) async -> Data? {
        image.jpegData(compressionQuality: 1)
    }
}
