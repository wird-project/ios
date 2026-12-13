import Foundation
import GRDB
import WirdDomain

/// The Collections, Programs, adhkār and hadith.
public extension CorpusReader {
    /// The corpus's Collections, in their order.
    func collections() throws -> [ShippedCollection] {
        try rows("""
        SELECT c.id AS id, c.name AS name_ar, c.colour AS colour,
               IIF(?, t.name, c.name) AS name, IIF(?, t.name_meaning, c.name_meaning) AS name_meaning,
               IIF(?, t.author, c.author) AS author, IIF(?, t.description, c.description) AS description
        FROM collection c LEFT JOIN collection_translation t ON t.collection_id = c.id
        ORDER BY c.position
        """, [english, english, english, english]) { row in
            ShippedCollection(
                id: row["id"], name: row["name"], arabicName: row["name_ar"], nameMeaning: row["name_meaning"],
                author: row["author"], summary: row["description"], colour: row["colour"]
            )
        }
    }

    /// Every Program, in its Collection's order, the Collections in theirs.
    func programs() throws -> [Program] {
        try read { database in
            try String.fetchAll(database, sql: """
            SELECT json_object(
                'id', p.id, 'collection_id', p.collection_id, 'position', p.position,
                'name', IIF(?, t.name, p.name), 'name_ar', p.name, 'picture', p.picture,
                'schedule', json(p.schedule),
                'practices', (SELECT json_group_array(json(practice)) FROM (
                    SELECT json_object('id', id, 'selection', json(selection), 'goal', json(goal), 'proof', json(proof))
                        AS practice
                    FROM practice WHERE program_id = p.id ORDER BY position
                ))
            )
            FROM program p JOIN collection c ON c.id = p.collection_id
            LEFT JOIN program_translation t ON t.program_id = p.id
            ORDER BY c.position, p.position
            """, arguments: [english]).map { try JSONDecoder().decode(Program.self, from: Data($0.utf8)) }
        }
    }

    /// One dhikr's Arabic and, where they are available, its translation and transliteration.
    func dhikr(id: Int) throws -> DhikrText? {
        try dhikrs(where: "WHERE d.id = ?", id).first
    }

    /// Every dhikr the corpus holds, in the order of its book.
    func adhkar() throws -> [DhikrText] {
        try dhikrs(where: "ORDER BY d.id")
    }

    /// The corpus translates into English only, so an Arabic translation is none.
    private func dhikrs(where clause: String, _ id: Int? = nil) throws -> [DhikrText] {
        var arguments: StatementArguments = [translation == .english]
        if let id {
            arguments += [id]
        }
        return try rows("""
        SELECT d.id AS id, d.text AS arabic, t.text AS translation, t.transliteration AS transliteration,
               d.from_ayah_id AS from_ayah_id, d.to_ayah_id AS to_ayah_id,
               (SELECT group_concat(h.reference || coalesce(char(10) || ht.reference, ''), char(10))
                FROM dhikr_hadith dh JOIN hadith h ON h.id = dh.hadith_id
                LEFT JOIN hadith_translation ht ON ht.hadith_id = h.id
                WHERE dh.dhikr_id = d.id) AS hadith_references
        FROM main.dhikr d
        LEFT JOIN dhikr_translation t ON t.dhikr_id = d.id AND ?
        \(clause)
        """, arguments) { row in
            var verse: Selection?
            if let first = row["from_ayah_id"] as Int?, let last = row["to_ayah_id"] as Int? {
                verse = first == last
                    ? .quranAyah(ayahID: first)
                    : .quranAyahRange(fromAyahID: first, toAyahID: last)
            }
            return DhikrText(
                id: row["id"], arabic: row["arabic"],
                translation: row["translation"], transliteration: row["transliteration"], verse: verse,
                hadithReferences: (row["hadith_references"] as String?)?.split(separator: "\n").map(String.init) ?? []
            )
        }
    }

    /// The hadith of these ids, in their order. The reference is in the corpus's language, or the other one while it
    /// has none.
    func hadith(ids: [Int]) throws -> [HadithText] {
        guard !ids.isEmpty else { return [] }
        let found = try rows("""
        SELECT h.id AS id, h.matn AS matn,
               COALESCE(IIF(?, t.reference, h.reference), t.reference, h.reference, '') AS reference
        FROM main.hadith h LEFT JOIN hadith_translation t ON t.hadith_id = h.id
        WHERE h.id IN (\(databaseQuestionMarks(count: ids.count)))
        """, [english] + StatementArguments(ids)) { row in
            HadithText(id: row["id"], matn: row["matn"], reference: row["reference"])
        }
        let byID = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
        return ids.compactMap { byID[$0] }
    }

    /// A dhikr's note, its hadith and its citations, in the corpus's language, or the other one's while it has none.
    func dhikrProvenance(dhikrID: Int) throws -> DhikrProvenance {
        let notes = english ? "dhikr_note_translation" : "dhikr_note"
        let citationTables = english
            ? ["dhikr_citation_translation", "dhikr_citation"]
            : ["dhikr_citation", "dhikr_citation_translation"]
        return try read { database in
            let note = try String.fetchOne(
                database, sql: "SELECT text FROM \(notes) WHERE dhikr_id = ?", arguments: [dhikrID]
            )
            var citations: [DhikrCitation] = []
            for table in citationTables where citations.isEmpty {
                citations = try Row.fetchAll(database, sql: """
                SELECT position, citation FROM \(table) WHERE dhikr_id = ? ORDER BY position
                """, arguments: [dhikrID]).map { DhikrCitation(position: $0["position"], citation: $0["citation"]) }
            }
            let hadithIDs = try Int.fetchAll(database, sql: """
            SELECT hadith_id FROM dhikr_hadith WHERE dhikr_id = ? ORDER BY hadith_id
            """, arguments: [dhikrID])
            return DhikrProvenance(note: note, citations: citations, hadithIDs: hadithIDs)
        }
    }
}
