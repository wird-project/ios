import Foundation

/// Raw values are the `corpus.source` primary key.
public enum CorpusSource: String, Sendable, CaseIterable, Codable {
    case quran = "Quran"
    case dhikr = "Dhikr"
    case hadith = "Hadith"
    case notes = "Notes"
}
