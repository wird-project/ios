import Foundation
import os
import WirdDomain
import WirdStore

/// Everything the Library's search looks through, as it stands when the reader pauses.
nonisolated struct SearchSources: Sendable {
    let texts: SearchedTexts
    let parts: MushafParts
    /// The reader's own.
    let collections: [OwnCollection]
    /// The reader's own Programs, then the shipped ones.
    let programs: [Program]
    let notes: [NoteText]

    /// `find`, away from the screen.
    @concurrent func found(_ typed: String) async -> SearchFound {
        find(typed)
    }

    /// The texts are searched from two letters, as the Qurʾān is. A Program is found by its name, or by reading
    /// something that was found, an āyah or a sūrah named too; a Collection of the reader's own by its name. What the
    /// Qurʾān itself gave is its tab's to show.
    func find(_ typed: String) -> SearchFound {
        let query = SearchQuery(typed)
        var found = SearchFound(typed: typed)
        if query.isWord {
            found.adhkar = texts.adhkar(query)
            found.notes = notes.saying(query)
        }
        let named = texts.quran.find(typed)
        var finds = Finds(adhkar: Set(found.adhkar.map(\.id)), notes: Set(found.notes.map(\.id)))
        named.hits?.forEach { finds.insert($0.ayah.place, in: parts) }
        if let asked = texts.quran.asked(typed) {
            if !asked.isMissing {
                finds.insert(asked.place, in: parts)
            }
        } else if named.numbered == nil, let surah = named.surahs.first, named.surahs.count == 1 {
            ayat(of: surah).forEach { finds.insert($0, in: parts) }
        }
        found.collections = collections.filter { query.isIn(SearchText.wordsKey($0.name)) }
        found.programs = programs.filter { !$0.practices.isEmpty && ($0.isNamed(query) || $0.holds(finds)) }
        if found.isEmpty, query.isWord {
            found.nearest = nearest(typed)
        }
        return found
    }

    private func ayat(of surah: MushafSurah) -> [MushafPlace] {
        texts.quran.ayat.lazy.map(\.place).filter { $0.ayah.surah.id == surah.id }
    }

    /// A word of the adhkār or the names one letter off what was typed, as they write it: not the Qurʾān's, which the
    /// Library would not find.
    private func nearest(_ typed: String) -> String? {
        let adhkar = texts.adhkar
        let names = programs.flatMap { [$0.name, $0.arabicName].compactMap(\.self) } + collections.map(\.name)
        let keys = adhkar.map(\.key) + names.map(SearchText.wordsKey)
        return SearchText.nearest(typed, in: keys).flatMap { word in
            let written = adhkar.map(\.words) + names
            return SearchText.written(word, in: zip(keys, written).lazy.filter { $0.0.contains(word) }.map(\.1))
        }
    }
}

@MainActor
extension SearchSources {
    /// What was typed, searched once the reader pauses and away from the screen; nil where the reader typed on
    /// meanwhile.
    static func found(
        _ typed: String, index: SearchIndex, corpus: Corpus, library: LibraryStore, notes: NoteStore
    ) async -> SearchFound? {
        try? await Task.sleep(for: SearchIndex.typingPause)
        guard !Task.isCancelled else { return nil }
        let interval = OSSignposter.search.beginInterval("Find", "\(typed.count) letters")
        defer { OSSignposter.search.endInterval("Find", interval) }
        let sources = await SearchSources(
            texts: index.prepare(), parts: corpus.parts,
            collections: library.ownCollections,
            programs: library.ownCollections.flatMap { library.ownPrograms(in: $0.id) } + library.shippedPrograms,
            notes: notes.all
        )
        let found = await sources.found(typed)
        return Task.isCancelled ? nil : found
    }
}
