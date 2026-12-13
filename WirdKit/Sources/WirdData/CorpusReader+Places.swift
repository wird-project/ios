import Foundation
import GRDB
import WirdDomain

/// Where things stand in the muṣḥaf: its sūrahs, āyāt, juzʾ, ḥizb, quarters and pages.
public extension CorpusReader {
    /// The identity of one āyah, without its text.
    func ayahReference(ayahID: Int) throws -> AyahReference? {
        try mushafPlace(ayahID: ayahID)?.ayah
    }

    /// The identity of one sūrah, without its text.
    func surahReference(surahID: Int) throws -> SurahReference? {
        try rows("\(surahSelect) WHERE s.id = ?", [surahID], Self.surah).first
    }

    /// Every sūrah the muṣḥaf prints, in its order.
    func surahReferences() throws -> [SurahReference] {
        try rows("\(surahSelect) ORDER BY s.id", [], Self.surah)
    }

    /// The āyāt of one sūrah, in its order.
    func ayahReferences(inSurah surahID: Int) throws -> [AyahReference] {
        try rows("\(placeSelect) WHERE a.surah = ? ORDER BY a.ayah", [surahID]) { Self.place($0).ayah }
    }

    /// Every juzʾ with the āyāt it opens and closes on.
    func juzReferences() throws -> [JuzReference] {
        try parts("SELECT id, first_ayah_id, last_ayah_id FROM quran_juz ORDER BY id")
    }

    /// Every ḥizb with the āyāt it opens and closes on.
    func hizbReferences() throws -> [JuzReference] {
        try parts("""
        SELECT hizb AS id, MIN(id) AS first_ayah_id, MAX(id) AS last_ayah_id FROM quran_ayah GROUP BY hizb ORDER BY hizb
        """)
    }

    /// The bounds first, then every āyah they name in one query.
    private func parts(_ sql: String) throws -> [JuzReference] {
        let bounds = try rows(sql) { row in
            (id: row["id"] as Int, first: row["first_ayah_id"] as Int, last: row["last_ayah_id"] as Int)
        }
        let ids = bounds.flatMap { [$0.first, $0.last] }
        let ayat = try rows(
            "\(placeSelect) WHERE a.id IN (\(databaseQuestionMarks(count: ids.count)))", StatementArguments(ids)
        ) { Self.place($0).ayah }
        let byID = Dictionary(uniqueKeysWithValues: ayat.map { ($0.id, $0) })
        return bounds.compactMap { bound in
            guard let first = byID[bound.first], let last = byID[bound.last] else { return nil }
            return JuzReference(id: bound.id, first: first, last: last)
        }
    }

    /// Where an āyah stands in the print.
    func mushafPlace(ayahID: Int) throws -> MushafPlace? {
        try rows("\(placeSelect) WHERE a.id = ?", [ayahID], Self.place).first
    }

    /// The place a page begins with.
    func mushafPlace(onPage page: Int) throws -> MushafPlace? {
        try rows("\(placeSelect) WHERE a.page = ? ORDER BY a.id LIMIT 1", [page], Self.place).first
    }

    /// Every sūrah with where it begins, in muṣḥaf order.
    func mushafSurahs() throws -> [MushafSurah] {
        try rows("\(placeSelect) WHERE a.ayah = 1 ORDER BY a.id") { MushafSurah(start: Self.place($0)) }
    }

    /// The 240 quarters with the words each begins on, in muṣḥaf order.
    func mushafQuarters() throws -> [MushafQuarter] {
        let starts = "SELECT MIN(id) FROM quran_ayah GROUP BY rub"
        let translations = try translation == nil ? [:] : translations(where: "WHERE ayah_id IN (\(starts))")
        return try rows("\(placeSelect) WHERE a.id IN (\(starts)) ORDER BY a.id") { row in
            MushafQuarter(
                id: row["rub"], start: Self.place(row), arabic: row["display_text"],
                translation: translations[row["id"]]
            )
        }
    }

    /// Every āyah as Search reads it, in muṣḥaf order, with its translation where the reader has one.
    func searchedAyat() throws -> [SearchedAyah] {
        let translations = try translations()
        return try rows("\(placeSelect) ORDER BY a.id") { row in
            SearchedAyah(place: Self.place(row), arabic: row["display_text"], translation: translations[row["id"]])
        }
    }

    /// The muṣḥaf page a Selection's first āyah is printed on.
    func openingPage(for selection: Selection) throws -> Int? {
        let filter = try AyahFilter(selection)
        return try read { database in
            try Int.fetchOne(database, sql: """
            SELECT a.page FROM quran_ayah a WHERE \(filter.clause) ORDER BY a.id LIMIT 1
            """, arguments: filter.arguments)
        }
    }

    /// How much of the muṣḥaf a Selection fills, or `nil` for an empty one.
    func mushafExtent(for selection: Selection) throws -> MushafExtent? {
        let filter = try AyahFilter(selection)
        return try rows("""
        SELECT COUNT(DISTINCT w.page * 100 + w.line) AS lines, MIN(w.page) AS first, MAX(w.page) AS last
        FROM quran_word w JOIN quran_ayah a ON a.id = w.ayah_id
        WHERE \(filter.clause)
        """, filter.arguments) { row -> MushafExtent? in
            guard let first = row["first"] as Int?, let last = row["last"] as Int? else { return nil }
            return MushafExtent(lines: row["lines"], pages: first ... last)
        }.first.flatMap(\.self)
    }
}

extension CorpusReader {
    private var placeSelect: String { """
    SELECT a.id AS id, a.ayah AS ayah, a.verse_key AS verse_key, a.page AS page, a.juz AS juz, a.rub AS rub,
           a.text_qpc_hafs AS display_text, s.id AS surah_id, s.name AS name_ar,
           COALESCE(st.name_simple, s.name) AS name_simple, s.ayah_count AS ayah_count
    FROM quran_ayah a
    JOIN quran_surah s ON s.id = a.surah
    \(surahTranslation)
    """ }

    private var surahSelect: String { """
    SELECT s.id AS surah_id, s.name AS name_ar, COALESCE(st.name_simple, s.name) AS name_simple,
           s.ayah_count AS ayah_count
    FROM quran_surah s
    \(surahTranslation)
    """ }

    /// The sūrahs' names in Latin letters are only in a translation's file: their Arabic names stand in for them.
    private var surahTranslation: String {
        isTranslated
            ? "LEFT JOIN quran.quran_surah_translation st ON st.surah_id = s.id"
            : "LEFT JOIN (SELECT NULL AS name_simple) st"
    }

    private static func place(_ row: Row) -> MushafPlace {
        MushafPlace(
            ayah: AyahReference(
                id: row["id"], surah: surah(row), ayahInSurah: row["ayah"], verseKey: row["verse_key"]
            ),
            page: row["page"], juz: row["juz"]
        )
    }

    private static func surah(_ row: Row) -> SurahReference {
        SurahReference(
            id: row["surah_id"], arabicName: row["name_ar"],
            nameSimple: row["name_simple"], ayahCount: row["ayah_count"]
        )
    }
}
