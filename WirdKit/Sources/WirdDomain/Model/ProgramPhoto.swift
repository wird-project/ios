import CoreGraphics
import Foundation

/// A photo the reader gave a Program, kept whole, with the part of it the picture shows.
public struct ProgramPhoto: Hashable, Sendable {
    /// The picture's own bytes.
    public let data: Data
    /// In fractions of the photo's width and height.
    public let crop: CGRect

    public init(data: Data, crop: CGRect) {
        self.data = data
        self.crop = crop
    }
}
