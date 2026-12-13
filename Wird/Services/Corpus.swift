import Foundation
import Network
import Observation
import os
import WirdData
import WirdDomain
import WirdStore

/// The corpus open for reading, and the Qurʾān in it, which TestFlight and App Store builds download first.
@Observable
final class Corpus {
    /// The language its texts are read in: the app's.
    let language: WirdLanguage
    /// Counts the Qurʾāns read since launch: 0 while there is none, and one more as each arrives. What keeps something
    /// of the Qurʾān reads it again as this changes.
    private(set) var quranRevision: Int
    /// Whether the Qurʾān is on the phone.
    var hasQuran: Bool { quranRevision > 0 }
    /// Where the Qurʾān stands while there is none yet.
    private(set) var wait: QuranWait
    /// When the last check for a newer Qurʾān was answered.
    private(set) var checkedAt: Date?
    /// The muṣḥaf's parts, read once, and again where that failed. None while there is no Qurʾān.
    var parts: MushafParts {
        guard hasQuran else { return MushafParts() }
        if let keptParts {
            return keptParts
        }
        keptParts = read("The muṣḥaf's parts") {
            try MushafParts(surahs: $0.mushafSurahs(), quarters: $0.mushafQuarters())
        }
        return keptParts ?? MushafParts()
    }

    /// What brings the Qurʾān. `nil` where none is brought: in a preview or a test, which stands as it was made.
    @ObservationIgnored private let download: QuranDownload?
    @ObservationIgnored private let makeReader: (WirdLanguage) throws -> any CorpusReading
    @ObservationIgnored private var opened: (any CorpusReading)?
    @ObservationIgnored private var keptParts: MushafParts?
    @ObservationIgnored private var ranges: [SharedPassage: SharedRange] = [:]
    @ObservationIgnored private var fetching: Task<QuranDownload.Outcome, Never>?

    /// `waiting` makes it stand as though there were no Qurʾān yet.
    init(
        language: WirdLanguage, download: QuranDownload? = nil, standingAt waiting: QuranWait? = nil,
        makeReader: @escaping (WirdLanguage) throws -> any CorpusReading
    ) {
        self.language = language
        self.download = download
        self.makeReader = makeReader
        let reader = Self.log("The corpus") { try makeReader(language) }
        opened = reader
        quranRevision = waiting == nil && reader?.hasQuran == true ? 1 : 0
        wait = waiting ?? .loading(0)
    }

    /// A view that reads from it is drawn again as another Qurʾān arrives.
    func reader() throws -> any CorpusReading {
        _ = quranRevision
        if let opened {
            return opened
        }
        let reader = try makeReader(language)
        opened = reader
        return reader
    }

    /// What was read, or `nil` where the corpus has none or the read failed, which the log then says.
    func read<Found>(_ what: String, _ read: (any CorpusReading) throws -> Found?) -> Found? {
        Self.log(what) { try read(reader()) }
    }

    private static func log<Found>(_ what: String, _ read: () throws -> Found?) -> Found? {
        do {
            return try read()
        } catch {
            Logger.app.error("\(what, privacy: .public) could not be read: \(error.kind, privacy: .public) \(error)")
            return nil
        }
    }

    private struct SharedPassage: Hashable {
        let selection: Selection
        let share: Share
    }

    /// The āyāt of a passage cut into shares, read once: My Wird and the Qurʾān tab ask for it with every minute.
    func sharedRange(of selection: Selection, by share: Share) -> SharedRange? {
        let passage = SharedPassage(selection: selection, share: share)
        if let range = ranges[passage] {
            return range
        }
        let range = read("A passage in shares") { try $0.sharedRange(of: selection, by: share) }
        ranges[passage] = range
        return range
    }

    /// Where an āyah stands in the muṣḥaf.
    func place(of ayahID: Int) -> MushafPlace? {
        read("An āyah's place") { try $0.mushafPlace(ayahID: ayahID) }
    }

    /// A page as it is printed.
    func page(_ number: Int) -> MushafPage? {
        read("Page \(number) of the muṣḥaf") { try $0.mushafPage(number) }
    }

    /// The āyāt that begin on a page.
    func ayat(onPage page: Int) -> ClosedRange<Int>? {
        read("A page's āyāt") { reader in
            guard let first = try reader.mushafPlace(onPage: page)?.id else { return nil }
            let next = Mushaf.pages.contains(page + 1) ? try reader.mushafPlace(onPage: page + 1) : nil
            return first ... max(first, next.flatMap { parts.ayah(before: $0.id) } ?? parts.ayat.last ?? first)
        }
    }

    /// «Al-Baqarah 255», what āyāt are called by their place.
    func name(of ayat: ClosedRange<Int>, in locale: Locale) -> String? {
        let selection: Selection = ayat.count == 1
            ? .quranAyah(ayahID: ayat.lowerBound)
            : .quranAyahRange(fromAyahID: ayat.lowerBound, toAyahID: ayat.upperBound)
        return read("A passage's name") { try SpanLabel.resolve(selection, using: $0)?.name(in: locale) }
    }

    /// A Practice's words, or none where they could not be read.
    func words(of practice: Practice, notes: NoteStore) -> PracticeWords {
        read("A Practice's words") { _ in try PracticeWords(practice, in: self, notes: notes) } ?? .empty
    }

    /// From its first āyah to the one before the next begins.
    func range(from start: MushafPlace, toBefore next: MushafPlace?, in locale: Locale) -> String {
        start.ayah.range(to: (end(before: next) ?? start).ayah, in: locale)
    }

    /// The pages a juzʾ is on: its last may be the one the next begins on.
    func pages(ofJuz juz: Int) -> ClosedRange<Int>? {
        guard let first = parts.start(ofJuz: juz),
              let last = end(before: parts.start(ofJuz: juz + 1))
        else { return nil }
        return first.page ... max(first.page, last.page)
    }

    private func end(before next: MushafPlace?) -> MushafPlace? {
        (next.map { parts.ayah(before: $0.id) } ?? parts.ayat.last).flatMap(place(of:))
    }

    /// The muṣḥaf at the āyāt of a Practice, with the rest faded. `nil` for a text that is not of the Qurʾān.
    func opening(at selection: Selection) -> MushafOpening? {
        read("What was looked up") { reader in
            var verses = selection
            if case let .dhikr(dhikrID) = selection {
                guard let verse = try reader.dhikr(id: dhikrID)?.verse else { return nil }
                verses = verse
            }
            let ayat = try reader.quranSpan(for: verses).ayat
            guard let first = ayat.first, let last = ayat.last,
                  let place = try reader.mushafPlace(ayahID: first.id)
            else {
                return nil
            }
            return MushafOpening(place: place, passage: first.id ... last.id)
        }
    }

    /// The muṣḥaf at one share of a reading.
    func opening(at share: ArraySlice<SharedRange.Ayah>) -> MushafOpening? {
        guard let first = share.first, let last = share.last else { return nil }
        return opening(at: .quranAyahRange(fromAyahID: first.id, toAyahID: last.id))
    }

    /// Where a Practice's text comes from, or `nil` where that could not be read.
    func source(of practice: Practice) -> PracticeSource? {
        read("A Practice's source") { try PracticeSource.resolve(practice, using: $0) }
    }

    // MARK: - The Qurʾān's download

    /// Checks for a newer Qurʾān, or brings the first one, saying how far it has come while there is none. Asked again
    /// meanwhile, it waits for the one under way.
    @discardableResult
    func fetchQuran(evenIfRecent: Bool = false) async -> QuranDownload.Outcome {
        guard let download else { return .unchanged }
        if let fetching {
            return await fetching.value
        }
        let fetching = Task { await fetch(with: download, evenIfRecent: evenIfRecent) }
        self.fetching = fetching
        defer { self.fetching = nil }
        return await fetching.value
    }

    private func fetch(with download: QuranDownload, evenIfRecent: Bool) async -> QuranDownload.Outcome {
        if !hasQuran {
            wait = .loading(0)
        }
        let outcome = await download.refresh(
            language, isFirst: !hasQuran, evenIfRecent: evenIfRecent
        ) { fraction in
            Task { @MainActor in
                if case .loading = self.wait {
                    self.wait = .loading(fraction)
                }
            }
        }
        checkedAt = await download.checkedAt(language)
        switch outcome {
        case .kept: quranArrived()
        case .offline: wait = .offline
        case .failed: wait = .failed
        case .full: wait = .full
        case .unchanged where !hasQuran: wait = .failed
        case .unchanged: break
        }
        return outcome
    }

    /// The internet back, a first download goes on by itself: after a moment, so that a connection that comes and
    /// goes is not asked again and again.
    func fetchQuranOnceOnline() async {
        guard !hasQuran, wait == .offline else { return }
        for await path in NWPathMonitor() where path.status == .satisfied {
            try? await Task.sleep(for: Self.steadyAfter)
            guard !Task.isCancelled else { return }
            await fetchQuran(evenIfRecent: true)
            return
        }
    }

    private static let steadyAfter = Duration.seconds(2)

    /// Another Qurʾān has arrived, and everything is read from it from now on. One that does not open leaves the one
    /// before it in use.
    func quranArrived() {
        guard let reader = Self.log("The Qurʾān that came", { try makeReader(language) }), reader.hasQuran else {
            if !hasQuran {
                wait = .failed
            }
            return
        }
        opened = reader
        (keptParts, ranges) = (nil, [:])
        quranRevision += 1
    }
}
