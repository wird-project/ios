import Foundation

/// Where a Practice's words come from: the hadith that carry them, whole, and the works named without their text.
public struct PracticeSource: Equatable, Sendable {
    /// The hadith it comes from.
    public let hadith: [HadithText]
    /// The compiler's references.
    public let citations: [DhikrCitation]

    /// Nothing known.
    public static let none = PracticeSource(hadith: [], citations: [])

    public init(hadith: [HadithText], citations: [DhikrCitation]) {
        self.hadith = hadith
        self.citations = citations
    }

    /// A Practice of the reader's own carries no proof, so a dhikr brings the hadith recorded against it.
    public static func resolve(_ practice: Practice, using reader: any CorpusReading) throws -> PracticeSource {
        var provenance = DhikrProvenance.none
        if case let .dhikr(dhikrID) = practice.selection {
            provenance = try reader.dhikrProvenance(dhikrID: dhikrID)
        }
        return try PracticeSource(
            hadith: reader.hadith(ids: practice.proof.isEmpty ? provenance.hadithIDs : practice.proof),
            citations: provenance.citations
        )
    }
}
