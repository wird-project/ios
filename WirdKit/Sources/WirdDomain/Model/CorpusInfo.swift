import Foundation

/// What the corpus says of itself: its versions, its counts and its names.
public struct CorpusInfo: Sendable, Equatable {
    /// The number of the corpus's release.
    public var corpusRelease: String
    /// The day the corpus was released, `YYYY-MM-DD`; `nil` before release 5.
    public var released: String?
    /// The edition of the Qurʾān's text, as its source gives it.
    public var quranEdition: String
    /// The name of the Qurʾān's translation, as its source gives it.
    public var quranTranslation: String?
    /// The day the Qurʾān's text last changed: a new day is a new version of it.
    public var quranBuiltAt: String

    /// How many adhkār there are.
    public var dhikrUnits: Int
    /// How many hadith there are.
    public var hadithUnits: Int
    /// The bodies of text it names.
    public var corpora: [CorpusSource: CorpusIdentity]

    public init(
        corpusRelease: String,
        released: String? = nil,
        quranEdition: String,
        quranTranslation: String? = nil,
        quranBuiltAt: String = "",
        dhikrUnits: Int,
        hadithUnits: Int,
        corpora: [CorpusSource: CorpusIdentity] = [:]
    ) {
        self.corpusRelease = corpusRelease
        self.released = released
        self.quranEdition = quranEdition
        self.quranTranslation = quranTranslation
        self.quranBuiltAt = quranBuiltAt
        self.dhikrUnits = dhikrUnits
        self.hadithUnits = hadithUnits
        self.corpora = corpora
    }

    /// Falls back to `source.rawValue` when the store has no row — never an invented title.
    public func name(of source: CorpusSource, arabicUI: Bool) -> String {
        corpora[source]?.display(arabicUI: arabicUI) ?? source.rawValue
    }
}
