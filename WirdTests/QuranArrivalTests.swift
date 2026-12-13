import Foundation
import SwiftUI
import Testing
@testable import Wird
import WirdData
import WirdDomain
import WirdStore
import WirdUI

/// A Qurʾān that arrives while the app is open is read from then on, without a launch.
@MainActor
struct QuranArrivalTests {
    fileprivate static func reader(_ language: WirdLanguage, over file: WirdLanguage) throws -> CorpusReader {
        let url = Bundle.main.url(forResource: CorpusReader.quranFileName(file), withExtension: "sqlite")
        return try CorpusReader(
            language: language, translation: language, bundle: .main, quranFiles: [#require(url)]
        )
    }

    @Test(.needsQuran) func theArabicFileServesInEnglishUntilTheEnglishOneIsThere() async {
        var file = WirdLanguage.arabic
        let corpus = Corpus(language: .english) { try Self.reader($0, over: file) }
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let app = AppModels.inMemory(corpus, searchFolder: folder)
        let kursi = Practice(adding: .quranAyah(ayahID: 2255))
        let arabic = corpus.words(of: kursi, notes: app.stores.notes)
        #expect(corpus.hasQuran && corpus.parts.surahs.allSatisfy { !$0.surah.nameSimple.isEmpty })
        #expect(arabic.lines.map(\.kind) == [.arabic])
        #expect(await app.search.prepare().quran.find("rain").hits?.isEmpty != false)

        file = .english
        corpus.quranArrived()
        let english = corpus.words(of: kursi, notes: app.stores.notes)
        #expect(english.lines.map(\.kind) == [.arabic, .translation])
        #expect(english.lines.first?.text.utf8.elementsEqual(arabic.lines[0].text.utf8) == true)
        #expect(corpus.parts.surahs.first?.surah.nameSimple == "Al-Fatihah")
        #expect(await app.search.prepare().quran.find("rain").hits?.isEmpty == false)
    }

    @Test(.needsQuran) func oneThatDoesNotOpenLeavesTheOneBefore() {
        var fails = false
        let corpus = Corpus(language: .arabic) {
            guard !fails else { throw CocoaError(.fileReadCorruptFile) }
            return try Self.reader($0, over: .arabic)
        }
        fails = true
        corpus.quranArrived()
        #expect(corpus.quranRevision == 1)
        #expect(corpus.place(of: 2255)?.page == 42)
    }
}

extension OnScreen {
    @MainActor
    struct ArrivalTests {
        /// A simulator cannot prove what it is, so a download asked for fails at once and says so in `wait`.
        @Test func nothingIsDownloadedBeforeTheReaderGoesOnFromItsSize() async throws {
            let corpus = Corpus(language: .english, download: QuranDownload()) { _ in
                throw CocoaError(.fileNoSuchFile)
            }
            let center = RecordingNotificationCenter()
            center.status = .authorized
            let app = AppModels.inMemory(corpus, notificationCenter: center)
            app.settings.set(FirstOpenStep.wird.rawValue, forKey: SettingKey.firstOpen)
            let life = Color.clear.modifier(AppLife(settings: app.settings)).environment(\.scenePhase, .active)
            try await Screen.show(life, in: app) { _ in
                let isForward = try await comes { app.reminders.permission.state == .allowed }
                #expect(isForward)
                try await Task.sleep(for: .milliseconds(700))
                #expect(corpus.wait == .loading(0))

                app.settings.set(FirstOpenStep.choose.rawValue, forKey: SettingKey.firstOpen)
                let isAsked = try await comes { corpus.wait == .failed }
                #expect(isAsked)
            }
        }

        @Test(.needsQuran) func whatIsShownOfTheQuranIsDrawnAgainAsAnotherArrives() async throws {
            var file = WirdLanguage.arabic
            let corpus = Corpus(language: .english) { try QuranArrivalTests.reader($0, over: file) }
            let app = AppModels.inMemory(corpus)
            app.stores.places.bookmark(2255, true)
            try await Screen.show(NavigationStack { BookmarksView { _ in } }, in: app) { screen in
                try await screen.stop { $0.accessibilityLabel?.contains("Page") == true }
                #expect(!screen.stops.contains { $0.accessibilityLabel?.contains("Al-Baqarah") == true })

                file = .english
                corpus.quranArrived()
                try await screen.stop { $0.accessibilityLabel?.contains("Al-Baqarah") == true }
            }
        }

        @Test(.needsQuran, arguments: ReadingMode.allCases)
        func aLaterQuranLeavesTheReaderWhereTheyAre(_ mode: ReadingMode) async throws {
            let app = AppModels.bundledPreview(language: .english)
            let opening = try MushafOpening(place: #require(app.corpus.place(of: 2255)))
            let reading = Binding.constant(opening.reading)
            let view = switch mode {
            case .page: AnyView(QuranReader(opening))
            case .scroll: AnyView(QuranScroll(reading: reading, foot: 0, title: "") { _, _ in })
            case .lines: AnyView(QuranLines(reading: reading, box: nil, title: "") { _, _ in })
            }
            try await Screen.show(view, in: app) { screen in
                let moment = Duration.milliseconds(700)
                try await screen.stop { $0.accessibilityLabel?.contains(/\p{Arabic}/) == true }
                try await Task.sleep(for: moment)
                let before = screen.places
                app.corpus.quranArrived()
                try await Task.sleep(for: moment)
                #expect(app.corpus.quranRevision == 2)
                #expect(screen.places == before)
            }
        }
    }
}

private extension Screen {
    /// Where each stop stands, and what it says.
    var places: [String] {
        stops.map { "\($0.accessibilityFrame) \($0.accessibilityLabel ?? "")" }
    }
}
