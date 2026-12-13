import Foundation

/// Which āyah it is, without its text.
public struct AyahReference: Identifiable, Sendable, Equatable {
    public let id: Int
    /// The sūrah it is in.
    public let surah: SurahReference
    /// Its number in the sūrah, from 1.
    public let ayahInSurah: Int
    /// The source's own 'S:A' key, e.g. "2:255".
    public let verseKey: String

    public init(id: Int, surah: SurahReference, ayahInSurah: Int, verseKey: String) {
        self.id = id
        self.surah = surah
        self.ayahInSurah = ayahInSurah
        self.verseKey = verseKey
    }
}
