import Foundation
import Observation
import os
import WirdDomain
import WirdStore

/// The texts of the corpus keyed for search.
nonisolated struct SearchedTexts: Sendable {
    let quran: QuranSearch
    /// In the book's order.
    let adhkar: [KeyedDhikr]

    func adhkar(_ query: SearchQuery) -> [DhikrText] {
        adhkar.filter { $0.isFound(by: query) }.map(\.dhikr)
    }
}

/// Keys the corpus for search, once and away from the screen: reading and keying every āyah takes half a second. The
/// Qurʾān's keys are kept on the phone for the next launch.
@Observable
final class SearchIndex {
    /// How long typing rests before a search begins.
    static let typingPause = Duration.milliseconds(150)

    /// `nil` while they are keyed, which starts at launch.
    private(set) var texts: SearchedTexts?

    @ObservationIgnored private let corpus: Corpus
    /// Where the Qurʾān's keys are kept, if they are.
    @ObservationIgnored private let folder: URL?
    @ObservationIgnored private var keying: Task<SearchedTexts, Never>?
    /// Which Qurʾān is keyed.
    @ObservationIgnored private var quranRevision = 0
    @ObservationIgnored private var nameKeys: [String: String] = [:]

    init(corpus: Corpus, folder: URL?) {
        self.corpus = corpus
        self.folder = folder
    }

    /// The texts keyed, waiting for them where that is under way. A Qurʾān that arrived since is keyed with them.
    @discardableResult
    func prepare() async -> SearchedTexts {
        if quranRevision != corpus.quranRevision {
            keying = nil
        }
        quranRevision = corpus.quranRevision
        let keying = keying ?? key()
        self.keying = keying
        let made = await keying.value
        if texts == nil || self.keying == keying {
            texts = made
        }
        if corpus.hasQuran, made.quran.ayat.isEmpty {
            // It could not be read: the next search tries again.
            self.keying = nil
        }
        return made
    }

    private func key() -> Task<SearchedTexts, Never> {
        let (reader, surahs) = (corpus.read("The corpus for search") { $0 }, corpus.parts.surahs)
        let file = file(for: corpus.read("The corpus's release") { try $0.corpusInfo() })
        return Task(priority: .utility) { await Self.keyed(reader, surahs, keysIn: file) }
    }

    /// Away from the screen, which what is read and keyed must not hold.
    @concurrent private static func keyed(
        _ reader: (any CorpusReading)?, _ surahs: [MushafSurah], keysIn file: URL?
    ) async -> SearchedTexts {
        let interval = OSSignposter.search.beginInterval("Index")
        defer { OSSignposter.search.endInterval("Index", interval) }
        let ayat = read { try reader?.searchedAyat() }
        return SearchedTexts(
            quran: QuranSearch(ayat: ayat, surahs: surahs, keys: keys(of: ayat, keptIn: file)),
            adhkar: read { try reader?.adhkar() }.map(KeyedDhikr.init)
        )
    }

    private nonisolated static func read<Text>(_ texts: () throws -> [Text]?) -> [Text] {
        do {
            return try texts() ?? []
        } catch {
            Logger.app.error("Texts to search could not be read: \(error.kind, privacy: .public) \(error)")
            return []
        }
    }

    private nonisolated static func keys(of ayat: [SearchedAyah], keptIn file: URL?) -> QuranSearch.Keys {
        guard let file, !ayat.isEmpty else { return QuranSearch.Keys(of: ayat) }
        if let kept = QuranSearch.Keys(contentsOf: file, count: ayat.count) {
            return kept
        }
        let keys = QuranSearch.Keys(of: ayat)
        let folder = file.deletingLastPathComponent()
        // Only a cache: where it cannot be written, the next launch keys them again.
        do {
            try? FileManager.default.removeItem(at: folder)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try keys.write(to: file)
        } catch {
            Logger.app.error("Search's keys could not be kept: \(error.kind, privacy: .public)")
        }
        return keys
    }

    /// The Qurʾān's keys as this build of the app makes them: another language or translation, a new corpus, or a new
    /// build that may key differently, makes them again. shortcut: builds from Xcode share one number, so delete the
    /// app after changing how text is keyed; keep the keys under a version of their own if that is forgotten.
    private func file(for info: CorpusInfo?) -> URL? {
        guard let info, let folder,
              let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        else { return nil }
        let language = "\(corpus.language.rawValue) \(info.quranTranslation ?? "")"
        let version = "\(language) \(info.quranBuiltAt) \(info.corpusRelease) \(build)"
        return folder.appending(path: String(version.map { $0.isLetter || $0.isNumber ? $0 : "-" }))
    }

    /// The Programs with something to say whose name holds the search, in either language. A name is keyed once.
    func programs(_ programs: [Program], matching search: String) -> [Program] {
        let query = SearchQuery(search)
        return programs.filter { $0.isNamed(query, key: key(ofName:)) }
    }

    private func key(ofName name: String) -> String {
        if let key = nameKeys[name] {
            return key
        }
        let key = SearchText.wordsKey(name)
        nameKeys[name] = key
        return key
    }
}

extension Program {
    /// Whether it has something to say and one of its names, or what its Program says of itself, holds the search.
    nonisolated func isNamed(
        _ query: SearchQuery, key: (String) -> String = { SearchText.wordsKey($0) }
    ) -> Bool {
        !practices.isEmpty && (query.typed.isEmpty
            || [name, arabicName, summary].contains { $0.map { query.isIn(key($0)) } ?? false })
    }
}

extension [NoteText] {
    nonisolated func saying(_ query: SearchQuery) -> [NoteText] {
        filter { query.isIn(SearchText.wordsKey("\($0.title) \($0.body)")) }
    }
}
