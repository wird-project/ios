import SwiftUI
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore
import WirdUI

extension OnScreen {
    /// What VoiceOver stops at in the muṣḥaf.
    @Suite(.needsQuran)
    @MainActor
    struct MushafVoiceOverTests {
        @Test func thePlaceIsSaidWithCommasAndAnAyahOffersItsMenuInOrder() async throws {
            try await showMushaf(at: 2255, in: .bundledPreview(language: .english)) { screen in
                let ayah = try await screen.stop { $0.accessibilityCustomActions?.isEmpty == false }
                let menu = ayah.accessibilityCustomActions?.map(\.name)
                #expect(menu?.first == "Translation", "the place is kept by itself")
                #expect(menu?.last == "Share")
                let heading = try await screen.stop { $0.accessibilityTraits.contains(.header) }
                #expect(heading.accessibilityLabel?.contains("·") == false)
            }
        }

        @Test func theBasmalaOverASurahIsSaidInTheCorpussWords() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let opening = try #require(try app.corpus.reader().quranSpan(for: .quranAyah(ayahID: 1001)).ayat
                .first)
            try await showMushaf(at: 78001, in: app) { screen in
                try await screen.stop(opening.canonicalText)
                #expect(!screen.stops.compactMap(\.accessibilityLabel).contains(MushafFace.basmala))
            }
        }

        @Test func aBookmarkIsSaidOfItsAyahInEveryView() async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.stores.places.bookmark(2255, true)
            let opening = try MushafOpening(place: #require(app.corpus.place(of: 2255)))
            let reading = Binding.constant(opening.reading)

            try await Screen.show(QuranReader(opening), in: app) { screen in
                try await screen.stop { $0.accessibilityValue == "255, Bookmarked" }
            }
            try await Screen.show(QuranScroll(reading: reading, foot: 0, title: "") { _, _ in }, in: app) { screen in
                try await screen.stop("Bookmarked")
            }
            try await Screen.show(QuranLines(reading: reading, box: nil, title: "") { _, _ in }, in: app) { screen in
                try await screen.stop("Bookmarked")
            }
        }

        @Test func anAyahReadInAShareIsSaidSoInScroll() async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.readInSharesForUITesting(read: 0)
            let entry = try #require(app.stores.myWird.programs.first)
            let opening = try #require(app.openings.share(of: entry.program, as: entry)).reading
            try await Screen.show(ScrollOfAShare(reading: opening), in: app) { screen in
                let first = try await screen
                    .stop { $0.accessibilityTraits.contains(.button) && $0.accessibilityValue == "" }
                #expect(first.accessibilityActivate())
                let read = try await screen.stop { $0.accessibilityValue == "Complete" }
                #expect(read.accessibilityTraits.contains(.button))
            }
        }

        @Test(arguments: [1, 9]) func scrollOpensWithItsAyahUnderTheBar(read: Int) async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.readInSharesForUITesting(read: read)
            app.settings.set(ReadingMode.scroll.rawValue, forKey: SettingKey.quranProgramView)
            let entry = try #require(app.stores.myWird.programs.first)
            let share = try #require(app.openings.share(of: entry.program, as: entry))
            try await Screen.show(QuranReader(share), in: app) { screen in
                try await screen.stop { $0.accessibilityValue == "Complete" }
                try await Task.sleep(for: .seconds(1))
                let tops = screen.stops.filter { $0.accessibilityValue == "" }.map(\.accessibilityFrame.minY)
                #expect(tops.contains { (130 ..< 150).contains($0) }, "\(tops)")
            }
        }

        @Test func anAyahOfAShareIsMarkedReadInLinesByTheOneStopUnderIt() async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.readInSharesForUITesting(read: 0)
            let entry = try #require(app.stores.myWird.programs.first)
            let opening = try #require(app.openings.share(of: entry.program, as: entry)).reading
            try await Screen.show(LinesOfAShare(reading: opening), in: app) { screen in
                let first = try await screen.stop("Al-Fatihah 1")
                #expect(first.accessibilityTraits.contains(.button))
                #expect(first.accessibilityHint == "Double-tap to complete")
                #expect(first.accessibilityCustomActions?.map(\.name) == ["Next"])
                #expect(!screen.said.contains("0 percent"))

                _ = first.accessibilityActivate()
                let second = try await screen.stop("Al-Fatihah 2")
                #expect(second.accessibilityCustomActions?.map(\.name) == ["Next", "Previous"])
                second.accessibilityCustomActions?.last.map { _ = $0.actionHandler?($0) }
                try await screen.stop { $0.accessibilityLabel == "Al-Fatihah 1" && $0.accessibilityValue == "Complete" }
            }
        }

        @Test func theSearchFieldOfTheMushafHasAName() async throws {
            try await Screen.show(MushafSearch { _, _ in }, in: .bundledPreview(language: .english)) { screen in
                try await screen.stop { $0 is UITextInput && $0.accessibilityLabel == "Search the Qur’an" }
            }
        }

        @Test func aJuzSaysItsPagesAndWhetherItIsOpen() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let place = try #require(app.corpus.place(of: 1001))
            try await Screen.show(ScrollView { MushafSections(list: .juz, here: place) { _ in } }, in: app) { screen in
                let third = try await screen.stop("Juzʾ 3, Pages 42–62")
                #expect(third.accessibilityTraits.contains(.header) && third.accessibilityTraits.contains(.button))
                #expect(third.accessibilityExpandedStatus == .expanded)
                _ = third.accessibilityActivate()
                try await screen.stop { $0.accessibilityLabel == "Juzʾ 3, Pages 42–62"
                    && $0.accessibilityExpandedStatus == .collapsed
                }
            }
        }

        @Test func theTabIsSaidInItsRowsOrderAndItsFieldIsNamed() async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.stores.places.bookmark(2255, true)
            try await Screen.show(QuranView(), in: app) { screen in
                try await screen
                    .stop { $0 is UITextInput && $0.accessibilityLabel == "Sūrah, juzʾ, ḥizb, page or word" }
                try await screen.says([
                    "Your Programs [h]", "Add a Qur’an Reading [b]", "Bookmarks [h]", "All 1, Bookmarks [b]",
                    "Al-Baqarah 255, Page 42, Juzʾ 3 [b]", "Sūrahs [b] [s]", "Juzʾ [b]", "Juzʾ 1 [h] [b]",
                ])
                let bookmark = try await screen.stop("Al-Baqarah 255, Page 42, Juzʾ 3")
                #expect(bookmark.accessibilityCustomActions?.isEmpty == false, "its menu is offered as actions")
                #expect(!screen.said.contains("none"))
            }
        }

        private func showMushaf(
            at ayahID: Int, in app: AppModels, _ read: @MainActor (Screen) async throws -> Void
        ) async throws {
            let place = try #require(app.corpus.place(of: ayahID))
            let view = QuranReader(MushafOpening(place: place, passage: ayahID ... ayahID))
            try await Screen.show(view, in: app, read)
        }
    }
}

private struct ScrollOfAShare: View {
    @State var reading: MushafReading

    var body: some View { QuranScroll(reading: $reading, foot: 0, title: "") { _, _ in } }
}

private struct LinesOfAShare: View {
    @State var reading: MushafReading

    var body: some View {
        QuranLines(reading: $reading, box: nil, title: "") { _, _ in }
    }
}
