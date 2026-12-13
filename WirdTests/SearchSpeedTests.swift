import Foundation
import Testing
@testable import Wird
import WirdData
import WirdDomain

/// How long Search takes. Each prints its median and expects nothing, so they run only where `WIRD_MEASURE` is set; run
/// with `test_device` to read a phone's own.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["WIRD_MEASURE"] != nil, "WIRD_MEASURE is not set"))
struct SearchSpeedTests {
    private let reader: CorpusReader
    private let search: QuranSearch
    /// Arabic as it is typed, taken from the print, so that none is typed here.
    private let arabic: [String]

    init() throws {
        reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        search = try QuranSearch(ayat: reader.searchedAyat(), surahs: reader.mushafSurahs())
        let words = search.ayat[1].arabic.split(separator: " ").map(String.init)
        arabic = [String(words[1].prefix(2)), words[1], "\(words[1]) \(words[2])"]
    }

    @Test func readingTheAyat() {
        time("reading the āyāt") { _ = try? reader.searchedAyat() }
    }

    @Test func keyingTheAyat() throws {
        let ayat = try reader.searchedAyat()
        let surahs = try reader.mushafSurahs()
        time("keying the āyāt") { _ = QuranSearch(ayat: ayat, surahs: surahs) }
    }

    @Test func loadingKeptKeys() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try search.keys.write(to: file)
        let (ayat, surahs) = (search.ayat, search.surahs)
        time("loading kept keys") {
            _ = QuranSearch(ayat: ayat, surahs: surahs, keys: QuranSearch.Keys(contentsOf: file, count: ayat.count))
        }
    }

    @Test func findingEnglish() {
        for typed in ["ra", "rain", "mercy", "the"] {
            time("finding «\(typed)»") { _ = search.find(typed) }
        }
    }

    @Test func findingArabic() {
        for (letters, typed) in arabic.enumerated() {
            time("finding Arabic \(letters + 1)") { _ = search.find(typed) }
        }
    }

    @Test func keyingTheAdhkar() throws {
        let adhkar = try reader.adhkar()
        time("keying the adhkar") { _ = adhkar.map(KeyedDhikr.init) }
    }

    @Test func findingInTheAdhkarAndTheNearestWord() throws {
        let adhkar = try reader.adhkar().map(KeyedDhikr.init)
        for typed in ["rain", arabic[1]] {
            time("finding in the adhkar") {
                let query = SearchQuery(typed)
                _ = adhkar.filter { $0.isFound(by: query) }
            }
        }
        time("the nearest word") {
            _ = SearchText.nearest("rian", in: search.keys.english + search.keys.arabic + adhkar.map(\.key))
        }
    }

    private func time(_ what: String, _ work: () -> Void) {
        let clock = ContinuousClock()
        let runs = (0 ..< 5).map { _ in clock.measure(work) }.sorted()
        print("⏱ \(what): \(runs[2].formatted(.units(allowed: [.milliseconds], fractionalPart: .show(length: 1))))")
    }
}
