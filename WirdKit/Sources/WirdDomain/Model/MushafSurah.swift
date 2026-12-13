import Foundation

/// A sūrah as a list of the whole muṣḥaf shows it.
public struct MushafSurah: Identifiable, Sendable, Equatable {
    /// Where its first āyah stands.
    public let start: MushafPlace

    public var id: Int { surah.id }
    /// The sūrah's name and length.
    public var surah: SurahReference { start.ayah.surah }

    public init(start: MushafPlace) {
        self.start = start
    }
}
