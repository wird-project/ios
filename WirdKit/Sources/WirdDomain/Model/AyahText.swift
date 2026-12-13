import Foundation

/// One āyah, in both of the corpus's encodings.
public struct AyahText: Identifiable, Sendable, Equatable {
    /// The corpus's id: the sūrah's number times a thousand, and the āyah's.
    public let id: Int
    /// «2:255», the sūrah and the āyah.
    public let verseKey: String
    /// Its number in the sūrah, from 1.
    public let ayahInSurah: Int
    /// `text_qpc_hafs`, as the screen draws it, the āyah's number in its own bytes.
    public let displayText: String
    /// `text_uthmani`, as it is copied and shared.
    public let canonicalText: String

    public init(id: Int, verseKey: String, ayahInSurah: Int, displayText: String, canonicalText: String) {
        self.id = id
        self.verseKey = verseKey
        self.ayahInSurah = ayahInSurah
        self.displayText = displayText
        self.canonicalText = canonicalText
    }
}
