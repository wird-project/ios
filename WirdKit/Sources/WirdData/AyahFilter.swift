import GRDB
import WirdDomain

/// The āyāt of a Selection, as a condition on `quran_ayah a`.
struct AyahFilter {
    let clause: String
    let arguments: StatementArguments

    init(_ selection: Selection) throws {
        switch selection {
        case let .quranAyah(ayahID):
            self.init("a.id = ?", [ayahID])
        case let .quranAyahRange(first, last):
            self.init("a.id BETWEEN ? AND ?", [first, last])
        case let .quranSurah(surahID):
            self.init("a.surah = ?", [surahID])
        case let .quranSurahRange(start, count):
            self.init("a.surah BETWEEN ? AND ?", [start, start + count - 1])
        case let .quranJuz(juzID):
            self.init("a.juz = ?", [juzID])
        case let .quranJuzRange(start, count):
            self.init("a.juz BETWEEN ? AND ?", [start, start + count - 1])
        case let .quranHizb(hizbID):
            self.init("a.hizb = ?", [hizbID])
        case let .quranHizbRange(start, count):
            self.init("a.hizb BETWEEN ? AND ?", [start, start + count - 1])
        case .dhikr, .note:
            throw CorpusReader.ReaderError.notAQuranSelection
        }
    }

    private init(_ clause: String, _ arguments: StatementArguments) {
        self.clause = clause
        self.arguments = arguments
    }
}
