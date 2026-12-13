import Foundation

/// One dhikr's words.
public struct DhikrText: Identifiable, Sendable, Equatable {
    public var id: Int
    /// The Arabic, byte for byte as the source has it.
    public var arabic: String
    /// The translation, where the reader's languages have one.
    public var translation: String?
    /// The words in Latin letters, where the corpus has them.
    public var transliteration: String?

    /// The āyāt this text is part of, or `nil` when it is not from the Qurʾān.
    public var verse: Selection?

    /// The references of the hadith it comes from, in Arabic and in English, as the corpus writes them.
    public var hadithReferences: [String]

    public init(
        id: Int, arabic: String, translation: String?, transliteration: String? = nil, verse: Selection? = nil,
        hadithReferences: [String] = []
    ) {
        self.id = id
        self.arabic = arabic
        self.translation = translation
        self.transliteration = transliteration
        self.verse = verse
        self.hadithReferences = hadithReferences
    }
}
