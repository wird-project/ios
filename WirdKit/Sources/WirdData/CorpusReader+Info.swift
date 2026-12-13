import Foundation
import GRDB
import WirdDomain

extension CorpusReader {
    /// What the corpus says of itself and of the Qurʾān's file: versions, counts and names.
    public func corpusInfo() throws -> CorpusInfo {
        try read { database in
            let translated = isTranslated
                ? "LEFT JOIN quran.corpus_translation t ON t.source = c.source"
                : "LEFT JOIN (SELECT NULL AS name, NULL AS description) t"
            let quran = hasQuran
                ? try Row.fetchOne(database, sql: """
                SELECT c.description AS description, t.description AS translation,
                       (SELECT value FROM quran.meta WHERE key = 'released') AS released
                FROM quran.corpus c \(translated) WHERE c.source = 'Quran'
                """)
                : nil
            let translation: String? = quran?["translation"]
            let corpora = try Row.fetchAll(database, sql: """
            SELECT c.source AS source, COALESCE(t.name, c.name, c.source) AS name, c.name AS name_ar
            FROM main.corpus c LEFT JOIN main.corpus_translation t ON t.source = c.source
            \(hasQuran ? """
            UNION ALL
            SELECT c.source, COALESCE(t.name, c.name), c.name
            FROM quran.corpus c \(translated) WHERE c.source = 'Quran'
            """ : "")
            """).reduce(into: [CorpusSource: CorpusIdentity]()) { acc, row in
                guard let source = CorpusSource(rawValue: row["source"]) else { return }
                acc[source] = CorpusIdentity(source: source, name: row["name"], arabicName: row["name_ar"])
            }
            return try CorpusInfo(
                corpusRelease: String
                    .fetchOne(database, sql: "SELECT value FROM main.meta WHERE key = 'release'") ?? "",
                released: String.fetchOne(database, sql: "SELECT value FROM main.meta WHERE key = 'released'"),
                quranEdition: (english ? translation : nil) ?? quran?["description"] ?? "",
                quranTranslation: translation.flatMap(Self.translationName),
                quranBuiltAt: quran?["released"] ?? "",
                dhikrUnits: Int.fetchOne(database, sql: "SELECT COUNT(*) FROM main.dhikr") ?? 0,
                hadithUnits: Int.fetchOne(database, sql: "SELECT COUNT(*) FROM main.hadith") ?? 0,
                corpora: corpora
            )
        }
    }

    /// The translation's name, as the Qurʾān file's description ends: «… Translation: Saheeh International.».
    /// shortcut: read from the description's words, until corpus gives the name a field of its own.
    static func translationName(_ description: String) -> String? {
        description.firstMatch(of: #/Translation: (.+?)\.?$/#).map { String($0.1) }
    }
}
