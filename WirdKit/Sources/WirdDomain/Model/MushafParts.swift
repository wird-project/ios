/// The parts of the muṣḥaf in their order: its sūrahs, and the quarters of its aḥzāb. Empty while there is no Qurʾān.
public struct MushafParts: Sendable, Equatable {
    /// The 114 sūrahs.
    public let surahs: [MushafSurah]
    /// The 240 quarters.
    public let quarters: [MushafQuarter]
    /// The id of every āyah.
    public let ayat: [Int]

    public init(surahs: [MushafSurah] = [], quarters: [MushafQuarter] = []) {
        self.surahs = surahs.sorted { $0.id < $1.id }
        self.quarters = quarters.sorted { $0.id < $1.id }
        ayat = self.surahs.flatMap { surah in (1 ... surah.surah.ayahCount).map { Mushaf.ayah($0, ofSurah: surah.id) } }
    }

    /// The āyāt of a passage, or every āyah.
    public func ayat(in passage: ClosedRange<Int>?) -> [Int] {
        guard let passage else { return ayat }
        guard let first = ayat.firstIndex(where: passage.contains) else { return [] }
        return Array(ayat[first...].prefix(while: passage.contains))
    }

    /// The āyah before this one.
    public func ayah(before id: Int) -> Int? {
        ayat.last { $0 < id }
    }

    /// The sūrahs that begin in a juzʾ.
    public func surahs(inJuz juz: Int) -> [MushafSurah] {
        surahs.filter { $0.start.juz == juz }
    }

    /// The eight quarters of a juzʾ.
    public func quarters(inJuz juz: Int) -> [MushafQuarter] {
        quarters.filter { $0.start.juz == juz }
    }

    /// Where a juzʾ begins.
    public func start(ofJuz juz: Int) -> MushafPlace? {
        quarters.first { $0.start.juz == juz }?.start
    }

    /// Where a ḥizb begins.
    public func start(ofHizb hizb: Int) -> MushafPlace? {
        quarters.first { $0.hizb == hizb }?.start
    }

    /// The ḥizb an āyah stands in.
    public func hizb(ofAyah id: Int) -> Int? {
        quarters.last { $0.start.id <= id }?.hizb
    }
}
