import Foundation

public extension Selection {
    /// The whole Qurʾān, which a reading finishes as a khatm.
    var isWholeQuran: Bool {
        switch self {
        case let .quranSurahRange(1, count): count == Mushaf.surahs.count
        case let .quranJuzRange(1, count): count == Mushaf.juz.count
        case let .quranHizbRange(1, count): count == Mushaf.hizb.count
        default: false
        }
    }

    /// Whether this is one sūrah, whole.
    var isSurah: Bool {
        if case .quranSurah = self {
            true
        } else {
            false
        }
    }

    /// The sūrah a Practice reads from where it reads from one alone.
    var surahID: Int? {
        switch self {
        case let .quranSurah(id): id
        case let .quranAyah(id): id / 1000
        case let .quranAyahRange(first, last) where first / 1000 == last / 1000: first / 1000
        default: nil
        }
    }

    /// Its āyāt, counted in its sūrah.
    func ayat(of surah: SurahReference) -> ClosedRange<Int>? {
        switch self {
        case .quranSurah: 1 ... surah.ayahCount
        case let .quranAyah(id): id % 1000 ... id % 1000
        case let .quranAyahRange(first, last): first % 1000 ... last % 1000
        default: nil
        }
    }

    /// Some āyāt of a sūrah, the whole of it as the sūrah; none past its last.
    static func ayat(_ ayat: ClosedRange<Int>, of surah: SurahReference) -> Selection? {
        guard ayat.lowerBound >= 1, ayat.upperBound <= surah.ayahCount else { return nil }
        if ayat == 1 ... surah.ayahCount {
            return .quranSurah(surahID: surah.id)
        }
        let base = surah.id * 1000
        return ayat.count == 1
            ? .quranAyah(ayahID: base + ayat.lowerBound)
            : .quranAyahRange(fromAyahID: base + ayat.lowerBound, toAyahID: base + ayat.upperBound)
    }
}
