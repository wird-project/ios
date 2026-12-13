import Foundation
import WirdDomain

/// Everything the app's search looks through, as it stands when the reader pauses.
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

    /// The texts are searched from two letters, as the Qurʾān is, and a bare number names places. A Program is found by
    /// its name, or by reading something that was found; a Collection of the reader's own by its name.
    func find(_ typed: String) -> SearchFound {
        let query = SearchQuery(typed)
        var found = SearchFound(typed: typed)
        if query.isWord {
            found.adhkar = texts.adhkar(query)
            found.notes = notes.saying(query)
        }
        let named = texts.quran.find(typed)
        found.ayat = named.hits ?? []
        var finds = Finds(adhkar: Set(found.adhkar.map(\.id)), notes: Set(found.notes.map(\.id)))
        found.ayat.forEach { finds.insert($0.ayah.place, in: parts) }
        if let asked = texts.quran.asked(typed) {
            found.places = [.ayah(asked.place)]
            if asked.isMissing {
                found.missing = asked
            } else {
                finds.insert(asked.place, in: parts)
            }
        } else if let numbered = named.numbered {
            found.places = places(numbered)
        } else {
            found.places = named.surahs.map(QuranFind.surah)
            if let surah = named.surahs.first, named.surahs.count == 1 {
                ayat(of: surah).forEach { finds.insert($0, in: parts) }
            }
        }
        found.collections = collections.filter { query.isIn(SearchText.wordsKey($0.name)) }
        found.programs = programs.filter { !$0.practices.isEmpty && ($0.isNamed(query) || $0.holds(finds)) }
        if found.isEmpty, query.isWord {
            found.nearest = nearest(typed)
        }
        return found
    }

    private func places(_ numbered: QuranSearch.Numbered) -> [QuranFind] {
        [
            numbered.surah.map(QuranFind.surah),
            numbered.juz.flatMap { juz in parts.start(ofJuz: juz).map { .juz(juz, $0) } },
            numbered.hizb.flatMap { hizb in parts.start(ofHizb: hizb).map { .hizb(hizb, $0) } },
            numbered.page.flatMap { page in texts.quran.start(ofPage: page).map { .page(page, $0) } },
        ].compactMap(\.self)
    }

    private func ayat(of surah: MushafSurah) -> [MushafPlace] {
        texts.quran.ayat.lazy.map(\.place).filter { $0.ayah.surah.id == surah.id }
    }

    /// A word of the texts or the names one letter off what was typed, as they write it.
    private func nearest(_ typed: String) -> String? {
        let (quran, adhkar) = (texts.quran, texts.adhkar)
        let names = programs.flatMap { [$0.name, $0.arabicName].compactMap(\.self) } + collections.map(\.name)
            + quran.surahs.flatMap { [$0.surah.nameSimple, $0.surah.arabicName] }
        let keys = quran.keys.english + quran.keys.arabic + adhkar.map(\.key) + names.map(SearchText.wordsKey)
        return SearchText.nearest(typed, in: keys).flatMap { word in
            let written = quran.ayat.map { $0.translation ?? "" } + quran.ayat.map(\.arabic)
                + adhkar.map(\.words) + names
            return SearchText.written(word, in: zip(keys, written).lazy.filter { $0.0.contains(word) }.map(\.1))
        }
    }
}
