import Foundation
import GRDB
@testable import WirdData
import WirdDomain

let combiningMarkSample = "a\u{0301}z\u{0654}"

let fixturePage = 42

let spacedGlyph = "\u{FC43}\u{0020}\u{FC44}"

struct Fixture {
    let adhkarPath: String
    let quranPath: String

    static func make() throws -> Fixture {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let adhkarPath = dir.appendingPathComponent("corpus-en.sqlite").path
        let quranPath = dir.appendingPathComponent("quran-en.sqlite").path

        try DatabaseQueue(path: adhkarPath).write { database in
            try createAdhkar(database)
            try fillAdhkar(database)
        }
        try DatabaseQueue(path: quranPath).write { database in
            try fillQuran(database)
            try fillPage(database)
        }
        return Fixture(adhkarPath: adhkarPath, quranPath: quranPath)
    }

    func reader(
        language: WirdLanguage = .arabic, translation: WirdLanguage? = .english, quranPaths: [String]? = nil
    ) throws -> CorpusReader {
        try CorpusReader(
            language: language, translation: translation, adhkarPath: adhkarPath, quranPaths: quranPaths ?? [quranPath]
        )
    }

    /// Changes the Qurʾān's file.
    func run(_ statement: String) throws {
        try DatabaseQueue(path: quranPath).write { try $0.execute(sql: statement) }
    }

    private static func createAdhkar(_ database: Database) throws {
        try database.execute(sql: """
        CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO meta VALUES ('release', '4');
        CREATE TABLE corpus (source TEXT PRIMARY KEY, name TEXT, description TEXT);
        CREATE TABLE corpus_translation (source TEXT PRIMARY KEY, name TEXT, description TEXT);
        INSERT INTO corpus_translation (source, name) VALUES ('Dhikr', 'Adhkar'), ('Sunan',
          'Not a corpus this app knows');
        INSERT INTO corpus (source, name) VALUES ('Sunan', NULL);
        CREATE TABLE dhikr (id INTEGER PRIMARY KEY, text TEXT, text_search TEXT, from_ayah_id INTEGER,
          to_ayah_id INTEGER);
        CREATE TABLE dhikr_translation (dhikr_id INTEGER PRIMARY KEY, text TEXT, transliteration TEXT);
        CREATE TABLE dhikr_note (dhikr_id INTEGER PRIMARY KEY, text TEXT NOT NULL);
        CREATE TABLE dhikr_note_translation (dhikr_id INTEGER PRIMARY KEY, text TEXT NOT NULL);
        CREATE TABLE dhikr_citation (dhikr_id INTEGER, position INTEGER, citation TEXT, PRIMARY KEY (dhikr_id,
          position));
        CREATE TABLE dhikr_citation_translation (dhikr_id INTEGER, position INTEGER, citation TEXT,
          PRIMARY KEY (dhikr_id, position));
        CREATE TABLE hadith (id INTEGER PRIMARY KEY, matn TEXT NOT NULL, matn_search TEXT NOT NULL,
          reference TEXT);
        CREATE TABLE hadith_translation (hadith_id INTEGER PRIMARY KEY, reference TEXT NOT NULL);
        CREATE TABLE dhikr_hadith (dhikr_id INTEGER NOT NULL, hadith_id INTEGER NOT NULL);
        CREATE TABLE collection (id INTEGER PRIMARY KEY, position INTEGER, colour TEXT, name TEXT,
          name_meaning TEXT, author TEXT, description TEXT);
        CREATE TABLE collection_translation (collection_id INTEGER PRIMARY KEY, name TEXT, name_meaning TEXT,
          author TEXT, description TEXT);
        CREATE TABLE program (id INTEGER PRIMARY KEY, collection_id INTEGER, position INTEGER,
          book_item INTEGER, name TEXT, schedule TEXT, picture TEXT NOT NULL);
        CREATE TABLE program_translation (program_id INTEGER PRIMARY KEY, name TEXT NOT NULL);
        CREATE TABLE practice (id INTEGER PRIMARY KEY, program_id INTEGER, position INTEGER, selection TEXT,
          goal TEXT, proof TEXT);
        """)
    }

    private static func fillAdhkar(_ database: Database) throws {
        try database.execute(sql: """
        INSERT INTO dhikr (id, text, text_search) VALUES (16, 'NOTE_BACKED_DHIKR', 'NOTE_BACKED_DHIKR');
        INSERT INTO dhikr_translation VALUES (15, 'TRANSLATION_EN', 'TRANSLITERATION');
        INSERT INTO dhikr_hadith VALUES (15, 19), (15, 7);
        INSERT INTO dhikr_note VALUES (16, 'NOTE_AR');
        INSERT INTO dhikr_note_translation VALUES (16, 'NOTE_EN');
        INSERT INTO dhikr_citation VALUES (16, 2, 'CITATION_AR_2'), (16, 1, 'CITATION_AR_1');
        INSERT INTO dhikr_citation_translation VALUES (16, 2, 'CITATION_2'), (16, 1, 'CITATION_1'), (17, 0,
          'ONLY_EN');
        INSERT INTO hadith VALUES (7, 'MATN_7', 'MATN_7', NULL);
        INSERT INTO hadith_translation VALUES (19, 'REF_19'), (7, 'REF_7');

        INSERT INTO collection VALUES (1, 1, 'henna', 'AR', 'AR_MEANING', 'AR_AUTHOR', 'AR_DESCRIPTION'),
          (5, 2, 'olive', 'AR_B', NULL, 'AR_AUTHOR', NULL);
        INSERT INTO collection_translation VALUES (1, 'Fixture', 'Meaning', 'Author', 'Description'),
          (5, 'Other', NULL, 'Author', NULL);
        INSERT INTO program VALUES
          (1, 1, 2, NULL, 'AR2',
            '{"resets":"daily","daily":{"from":{"anchor":"asr","offset_minutes":0},'
          || '"to":{"anchor":"maghrib","offset_minutes":-5}}}', 'PICTURE_1'),
          (2, 1, 1, 1, 'AR1',
            '{"resets":"daily","daily":{"from":{"anchor":"fajr","offset_minutes":0},'
          || '"to":{"anchor":"sunrise","offset_minutes":0}}}', 'PICTURE_2'),
          (3, 1, 3, 2, 'AR3', NULL, 'PICTURE_1'),
          (4, 5, 1, NULL, 'AR4', NULL, 'PICTURE_1');
        INSERT INTO program_translation VALUES (1, 'Second'), (2, 'First'), (3, 'Third'), (4, 'Fourth');
        INSERT INTO practice VALUES
          (12, 1, 1, '{"kind":"quran_ayah_range","from_ayah_id":3190,"to_ayah_id":3200}',
            '{"count":1,"open":false}', '[]'),
          (22, 2, 2, '{"kind":"dhikr","dhikr_id":16}', NULL, '[]'),
          (21, 2, 1, '{"kind":"dhikr","dhikr_id":15}', '{"count":3,"open":true}', '[19]');
        """)
        try database.execute(
            sql: "INSERT INTO corpus (source, name) VALUES ('Dhikr', ?)",
            arguments: [combiningMarkSample]
        )
        try database.execute(
            sql: "INSERT INTO dhikr (id, text, text_search) VALUES (15, ?, ?)",
            arguments: [combiningMarkSample, combiningMarkSample]
        )
        try database.execute(
            sql: "INSERT INTO hadith VALUES (19, ?, ?, 'REF_19_AR')",
            arguments: [combiningMarkSample, combiningMarkSample]
        )
    }

    private static func fillQuran(_ database: Database) throws {
        try database.execute(sql: """
        PRAGMA user_version = \(CorpusReader.quranFormat);
        CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO meta VALUES ('format_version', '1'), ('language', 'en'), ('released', '2026-12-11');
        CREATE TABLE corpus (source TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT);
        INSERT INTO corpus VALUES ('Quran', 'AR_QURAN', 'AR_EDITION'), ('Dhikr', 'Old', 'Old');
        CREATE TABLE corpus_translation (source TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT);
        INSERT INTO corpus_translation VALUES ('Quran', 'The Qur''an',
          'Madinah 1421H. Translation: Fixture Translation.');
        """)

        try database.execute(sql: """
        CREATE TABLE quran_surah (id INTEGER PRIMARY KEY, name TEXT NOT NULL, ayah_count INTEGER NOT NULL);
        CREATE TABLE quran_surah_translation (surah_id INTEGER PRIMARY KEY, name_simple TEXT NOT NULL);
        INSERT INTO quran_surah_translation VALUES (2, 'Al-Baqarah');
        """)
        try database.execute(sql: """
        CREATE TABLE quran_ayah (
          id INTEGER PRIMARY KEY, surah INTEGER NOT NULL,
          ayah INTEGER NOT NULL, verse_key TEXT NOT NULL,
          juz INTEGER NOT NULL, rub INTEGER NOT NULL DEFAULT 1, page INTEGER NOT NULL,
          text_uthmani TEXT NOT NULL, text_qpc_hafs TEXT NOT NULL)
        """)
        try database.execute(
            sql: "INSERT INTO quran_surah (id, name, ayah_count) VALUES (?, ?, ?)",
            arguments: [2, combiningMarkSample, 286]
        )
        try database.execute(sql: """
        INSERT INTO quran_ayah (id, surah, ayah, verse_key, juz, page, text_uthmani, text_qpc_hafs)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """, arguments: [2255, 2, 255, "2:255", 3, fixturePage, combiningMarkSample, combiningMarkSample])
        try database.execute(sql: """
        INSERT INTO quran_ayah (id, surah, ayah, verse_key, juz, page, text_uthmani, text_qpc_hafs)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """, arguments: [2256, 2, 256, "2:256", 3, fixturePage, "U_256", "Q_256"])

        try database.execute(sql: """
        CREATE TABLE quran_juz (
          id INTEGER PRIMARY KEY, first_ayah_id INTEGER NOT NULL, last_ayah_id INTEGER NOT NULL)
        """)
        try database.execute(
            sql: "INSERT INTO quran_juz (id, first_ayah_id, last_ayah_id) VALUES (?, ?, ?)",
            arguments: [3, 2255, 2256]
        )
    }

    private static func fillPage(_ database: Database) throws {
        try database.execute(sql: """
        CREATE TABLE quran_page_line (
          page INTEGER NOT NULL, line INTEGER NOT NULL, kind TEXT NOT NULL,
          surah INTEGER, PRIMARY KEY (page, line))
        """)
        try database.execute(sql: """
        CREATE TABLE quran_word (
          ayah_id INTEGER NOT NULL, position INTEGER NOT NULL, location TEXT NOT NULL,
          char_type TEXT NOT NULL, glyph TEXT NOT NULL, page INTEGER NOT NULL,
          line INTEGER NOT NULL, text_uthmani TEXT NOT NULL,
          PRIMARY KEY (ayah_id, position))
        """)
        for (index, kind) in ["surah_name", "basmala", "ayah", "ayah"].enumerated() {
            try database.execute(
                sql: "INSERT INTO quran_page_line (page, line, kind, surah) VALUES (?, ?, ?, ?)",
                arguments: [fixturePage, index + 1, kind, index == 0 ? 2 : nil]
            )
        }
        let words: [StatementArguments] = [
            [2255, 2, "2:255:2", "\u{FC42}", fixturePage, 3, "w2"],
            [2255, 1, "2:255:1", "\u{FC41}", fixturePage, 3, combiningMarkSample],
            [2255, 3, "2:255:3", spacedGlyph, fixturePage, 3, "w3"],
            [2256, 1, "2:256:1", "\u{FC46}", fixturePage, 4, "w4"],
        ]
        for word in words {
            try database.execute(sql: """
            INSERT INTO quran_word (ayah_id, position, location, char_type, glyph, page, line, text_uthmani)
            VALUES (?, ?, ?, 'word', ?, ?, ?, ?)
            """, arguments: word)
        }
    }
}
