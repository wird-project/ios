import Foundation
import GRDB
import WirdDomain

/// The Qurʾān's words: a span's, a page's, and their translation.
public extension CorpusReader {
    /// A Qurʾān range's āyāt, each with the juzʾ, ḥizb or page the share ends on.
    func sharedRange(of selection: Selection, by share: Share) throws -> SharedRange {
        let filter = try AyahFilter(selection)
        let unit = switch share.unit {
        case .juz: "a.juz"
        case .hizb: "a.hizb"
        case .pages: "a.page"
        case .ayat: "ROW_NUMBER() OVER (ORDER BY a.id)"
        case .whole: "1"
        }
        return try SharedRange(amount: share.amount, ayat: rows("""
        SELECT a.id AS id, \(unit) AS unit FROM quran_ayah a WHERE \(filter.clause) ORDER BY a.id
        """, filter.arguments) { SharedRange.Ayah(id: $0["id"], unit: $0["unit"]) })
    }

    /// The text of every āyah a Selection covers, in muṣḥaf order.
    func quranSpan(for selection: Selection) throws -> QuranSpanText {
        let filter = try AyahFilter(selection)
        return try QuranSpanText(ayat: rows(
            "\(Self.textSelect) WHERE \(filter.clause) ORDER BY a.id", filter.arguments, Self.text
        ))
    }

    /// One muṣḥaf page: the lines it prints and the text of the āyāt on it. `nil` is a page it does not have.
    func mushafPage(_ page: Int) throws -> MushafPage? {
        guard Mushaf.pages.contains(page) else { return nil }
        let words = try rows("""
        SELECT w.line AS line, w.ayah_id AS ayah_id, w.position AS position, w.glyph AS glyph, w.text_uthmani AS text,
               w.position = (SELECT MAX(position) FROM quran_word WHERE ayah_id = w.ayah_id) AS is_ayah_end
        FROM quran_word w
        WHERE w.page = ?
        ORDER BY w.line, w.ayah_id, w.position
        """, [page]) { row in
            (line: row["line"] as Int, word: MushafWord(
                ayahID: row["ayah_id"], position: row["position"], isAyahEnd: row["is_ayah_end"],
                glyph: row["glyph"], text: row["text"]
            ))
        }
        let byLine = Dictionary(grouping: words, by: \.line)
        let lines = try rows("""
        SELECT line, kind, surah FROM quran_page_line WHERE page = ? ORDER BY line
        """, [page]) { row in
            guard let kind = MushafLine.Kind(rawValue: row["kind"]) else {
                throw ReaderError.unknownLine(row["kind"], page: page)
            }
            let number: Int = row["line"]
            return MushafLine(number: number, kind: kind, surah: row["surah"], words: byLine[number]?.map(\.word) ?? [])
        }
        let ayat = try rows("\(Self.textSelect) WHERE a.page = ? ORDER BY a.id", [page], Self.text)
        return MushafPage(number: page, lines: lines, ayat: ayat)
    }

    /// The translation of the āyāt a Selection covers, from one named work. `nil` where the reader has none.
    func quranTranslation(for selection: Selection) throws -> QuranTranslation? {
        let filter = try AyahFilter(selection)
        guard translation != nil, isTranslated else { return nil }
        let lines = try rows("""
        SELECT t.text AS text
        FROM quran.quran_ayah_translation t JOIN quran_ayah a ON a.id = t.ayah_id
        WHERE \(filter.clause) ORDER BY a.id
        """, filter.arguments) { $0["text"] as String }
        let description = try rows("SELECT description FROM quran.corpus_translation WHERE source = 'Quran'") {
            $0["description"] as String?
        }.first.flatMap(\.self)
        guard !lines.isEmpty, let attribution = description.flatMap(Self.translationName) else { return nil }
        return QuranTranslation(attribution: attribution, lines: Self.withoutFootnoteMarkers(lines))
    }
}

extension CorpusReader {
    private static let textSelect = """
    SELECT a.id AS id, a.verse_key AS verse_key, a.ayah AS ayah,
           a.text_qpc_hafs AS display_text, a.text_uthmani AS canonical_text
    FROM quran_ayah a
    """

    private static func text(_ row: Row) -> AyahText {
        AyahText(
            id: row["id"], verseKey: row["verse_key"], ayahInSurah: row["ayah"],
            displayText: row["display_text"], canonicalText: row["canonical_text"]
        )
    }

    /// The translation of each āyah by its id; empty where the Qurʾān's file holds none.
    func translations(where clause: String = "") throws -> [Int: String] {
        guard isTranslated else { return [:] }
        let found = try rows("SELECT ayah_id, text FROM quran.quran_ayah_translation \(clause)") { row in
            (id: row["ayah_id"] as Int, text: row["text"] as String)
        }
        return Dictionary(uniqueKeysWithValues: zip(found.map(\.id), Self.withoutFootnoteMarkers(found.map(\.text))))
    }

    private static func withoutFootnoteMarkers(_ lines: [String]) -> [String] {
        let marker = #/ ?<sup foot_note=\d+>\d+</sup>/#
        return lines.map { $0.replacing(marker, with: "") }
    }
}
