import Foundation
import WirdDomain

/// What was found, by where it stands: the āyāt with the sūrahs, ajzāʾ and aḥzāb they are part of, the adhkar and
/// Notes.
nonisolated struct Finds: Sendable {
    var ayat: Set<Int> = []
    var surahs: Set<Int> = []
    var juz: Set<Int> = []
    var hizbs: Set<Int> = []
    var adhkar: Set<Int> = []
    var notes: Set<UUID> = []

    mutating func insert(_ place: MushafPlace, in parts: MushafParts) {
        ayat.insert(place.id)
        surahs.insert(place.ayah.surah.id)
        juz.insert(place.juz)
        if let hizb = parts.hizb(ofAyah: place.id) {
            hizbs.insert(hizb)
        }
    }
}

extension Program {
    /// Whether one of its practices is or holds something found: an āyah alone or in its sūrah, juzʾ or ḥizb, a dhikr,
    /// a Note.
    nonisolated func holds(_ held: Finds) -> Bool {
        practices.contains { practice in
            switch practice.selection {
            case let .quranAyah(id): held.ayat.contains(id)
            case let .quranAyahRange(first, last): (first ... last).contains(where: held.ayat.contains)
            case let .quranSurah(id): held.surahs.contains(id)
            case let .quranSurahRange(start, count): (start ..< start + count).contains(where: held.surahs.contains)
            case let .quranJuz(id): held.juz.contains(id)
            case let .quranJuzRange(start, count): (start ..< start + count).contains(where: held.juz.contains)
            case let .quranHizb(id): held.hizbs.contains(id)
            case let .quranHizbRange(start, count): (start ..< start + count).contains(where: held.hizbs.contains)
            case let .dhikr(id): held.adhkar.contains(id)
            case let .note(id): held.notes.contains(id)
            }
        }
    }
}
