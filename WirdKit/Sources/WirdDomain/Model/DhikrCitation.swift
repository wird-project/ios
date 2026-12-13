import Foundation

/// One reference the compiler gives for a dhikr.
public struct DhikrCitation: Identifiable, Sendable, Equatable {
    /// Its place among the dhikr's references.
    public let position: Int
    /// The reference, in the compiler's words.
    public let citation: String
    public var id: Int {
        position
    }

    public init(position: Int, citation: String) {
        self.position = position
        self.citation = citation
    }
}
