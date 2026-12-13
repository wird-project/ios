import Foundation

/// What a Practice says: a dhikr, a stretch of the Qurʾān, or a Note of the reader's.
public enum Selection: Sendable, Hashable {
    case dhikr(dhikrID: Int)
    case quranAyah(ayahID: Int)
    case quranAyahRange(fromAyahID: Int, toAyahID: Int)
    case quranSurah(surahID: Int)
    case quranSurahRange(startSurahID: Int, count: Int)
    case quranJuz(juzID: Int)
    case quranJuzRange(startJuzID: Int, count: Int)
    case quranHizb(hizbID: Int)
    case quranHizbRange(startHizbID: Int, count: Int)
    case note(noteID: UUID)
}

public extension Selection {
    /// The corpus its text is read from.
    var corpus: CorpusSource {
        switch self {
        case .dhikr: .dhikr
        case .quranAyah, .quranAyahRange, .quranSurah,
             .quranSurahRange, .quranJuz, .quranJuzRange,
             .quranHizb, .quranHizbRange: .quran
        case .note: .notes
        }
    }

    /// Whether this is long enough to be read in shares: any stretch of the Qurʾān but a single āyah.
    var isQuranRange: Bool {
        if case .quranAyah = self {
            return false
        }
        return corpus == .quran
    }
}

extension Selection: Codable {
    private enum Kind: String, Codable {
        case dhikr
        case quranAyah = "quran_ayah"
        case quranAyahRange = "quran_ayah_range"
        case quranSurah = "quran_surah"
        case quranSurahRange = "quran_surah_range"
        case quranJuz = "quran_juz"
        case quranJuzRange = "quran_juz_range"
        case quranHizb = "quran_hizb"
        case quranHizbRange = "quran_hizb_range"
        case note
    }

    private enum CodingKeys: String, CodingKey {
        case kind, count
        case dhikrID = "dhikr_id"
        case ayahID = "ayah_id"
        case fromAyahID = "from_ayah_id"
        case toAyahID = "to_ayah_id"
        case surahID = "surah_id"
        case startSurahID = "start_surah_id"
        case juzID = "juz_id"
        case startJuzID = "start_juz_id"
        case hizbID = "hizb_id"
        case startHizbID = "start_hizb_id"
        case noteID = "note_id"
    }

    /// Reads a Selection as the corpus and the reader's store write it.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func number(_ key: CodingKeys) throws -> Int {
            try container.decode(Int.self, forKey: key)
        }

        self = switch try container.decode(Kind.self, forKey: .kind) {
        case .dhikr: try .dhikr(dhikrID: number(.dhikrID))
        case .quranAyah: try .quranAyah(ayahID: number(.ayahID))
        case .quranAyahRange: try .quranAyahRange(fromAyahID: number(.fromAyahID), toAyahID: number(.toAyahID))
        case .quranSurah: try .quranSurah(surahID: number(.surahID))
        case .quranSurahRange: try .quranSurahRange(startSurahID: number(.startSurahID), count: number(.count))
        case .quranJuz: try .quranJuz(juzID: number(.juzID))
        case .quranJuzRange: try .quranJuzRange(startJuzID: number(.startJuzID), count: number(.count))
        case .quranHizb: try .quranHizb(hizbID: number(.hizbID))
        case .quranHizbRange: try .quranHizbRange(startHizbID: number(.startHizbID), count: number(.count))
        case .note: try .note(noteID: container.decode(UUID.self, forKey: .noteID))
        }
    }

    /// Writes the Selection's kind and the ids and counts it has.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        func write(_ kind: Kind, _ numbers: KeyValuePairs<CodingKeys, Int>) throws {
            try container.encode(kind, forKey: .kind)
            for (key, number) in numbers {
                try container.encode(number, forKey: key)
            }
        }

        switch self {
        case let .dhikr(dhikrID): try write(.dhikr, [.dhikrID: dhikrID])
        case let .quranAyah(ayahID): try write(.quranAyah, [.ayahID: ayahID])
        case let .quranAyahRange(first, last): try write(.quranAyahRange, [.fromAyahID: first, .toAyahID: last])
        case let .quranSurah(surahID): try write(.quranSurah, [.surahID: surahID])
        case let .quranSurahRange(start, count): try write(.quranSurahRange, [.startSurahID: start, .count: count])
        case let .quranJuz(juzID): try write(.quranJuz, [.juzID: juzID])
        case let .quranJuzRange(start, count): try write(.quranJuzRange, [.startJuzID: start, .count: count])
        case let .quranHizb(hizbID): try write(.quranHizb, [.hizbID: hizbID])
        case let .quranHizbRange(start, count): try write(.quranHizbRange, [.startHizbID: start, .count: count])
        case let .note(noteID):
            try write(.note, [:])
            try container.encode(noteID, forKey: .noteID)
        }
    }
}
