import Foundation

/// The note, the citations and the hadith recorded against a Dhikr Unit.
public struct DhikrProvenance: Sendable, Equatable {
    /// The compiler's note on it, if there is one.
    public let note: String?
    /// The references the compiler gives, in their order.
    public let citations: [DhikrCitation]
    /// The hadith it comes from.
    public let hadithIDs: [Int]

    /// Nothing known.
    public static let none = DhikrProvenance(note: nil, citations: [])

    public init(note: String?, citations: [DhikrCitation], hadithIDs: [Int] = []) {
        self.note = note
        self.citations = citations
        self.hadithIDs = hadithIDs
    }
}
