import SwiftUI
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore

extension OnScreen {
    /// What the Library's pages say where there is nothing to show.
    @MainActor
    struct LibraryPagesTests {
        @Test func aSearchInOneKindSaysItFoundNothingAndWhereItLooked() async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.stores.notes.create(in: nil, title: "", body: "Mine", firstSetNamed: "Notes")
            await app.search.prepare()
            try await Screen.show(NavigationStack { AdhkarList(held: [], add: { _ in }, search: "zzzz") }, in: app) {
                try await $0.says([
                    "No Results for “zzzz” [h]", "Searched adhkar only. Check the spelling, or try another word.",
                ])
            }
            try await Screen.show(NavigationStack { NotesList(held: [], add: { _ in }, search: "zzzz") }, in: app) {
                try await $0.says([
                    "No Results for “zzzz” [h]",
                    """
                    Searched your Notes only. Check the spelling, or try another word. You can also write your own \
                    words as a Note.
                    """,
                    "New Note [b]",
                ])
            }
        }

        @Test func aListThatCannotBeReadSaysSo() async throws {
            let app = AppModels.inMemory(Corpus(language: .english) { _ in throw CocoaError(.fileReadUnknown) })
            await app.search.prepare()
            for list in [AnyView(AdhkarList(held: [], add: { _ in })), AnyView(QuranList(held: [], add: { _ in }))] {
                try await Screen.show(NavigationStack { list }, in: app) { screen in
                    try await screen.stop("This text didn’t open.")
                    try await screen.stop("Try Again")
                }
            }
        }

        @Test func aTextThatDoesNotOpenIsNotAddedAndIsNamedSoInAList() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let lost = Practice(adding: .dhikr(dhikrID: 999_999))
            #expect(app.corpus.words(of: lost, notes: app.stores.notes).listName(in: Locale(identifier: "en"))
                == ("This text didn’t open.", false))
            try await Screen.show(NavigationStack { AddingPage(practice: lost) { _ in } }, in: app) { screen in
                try await screen.stop("This text didn’t open.")
                #expect(try await screen.stop("Add").accessibilityTraits.contains(.notEnabled))
            }
        }
    }

    /// A photo is placed in its window with no drag, and is drawn as it is in both directions of writing.
    @MainActor
    struct MoveAndScaleScreenTests {
        /// Red on its left half, blue on its right.
        private let photo = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 200)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
            UIColor.blue.setFill()
            context.fill(CGRect(x: 200, y: 0, width: 200, height: 200))
        }

        @Test func itsSizeAndItsPlaceAreSetByControls() async throws {
            var chosen: CGRect?
            let page = MoveAndScale(image: photo) { chosen = $0 }
            try await Screen.show(page, in: .bundledPreview(language: .english)) { screen in
                let across = try await screen.stop("Place, left to right")
                #expect(screen.said == [
                    "Move and Scale [h]", "Smaller [b]", "Larger [b]", "Place, left to right", "Cancel [b]",
                    "Choose [b]",
                ])
                #expect(across.accessibilityValue == "50%")
                for _ in 1 ... 5 {
                    across.accessibilityDecrement()
                }
                try await screen.stop { $0.accessibilityValue == "0%" }
                _ = try await screen.stop("Larger").accessibilityActivate()
                try await screen.stop { $0.accessibilityLabel == "Larger" && $0.accessibilityValue == "125%" }
                try await screen.stop("Place, top to bottom")
                _ = try await screen.stop("Choose").accessibilityActivate()
            }
            let crop = try #require(chosen)
            #expect(crop.minX < 0.11 && crop.maxX < 0.5, "the left of the photo was asked for: \(crop)")
        }

        @Test(arguments: [LayoutDirection.leftToRight, .rightToLeft])
        func thePartDrawnIsThePartKept(_ direction: LayoutDirection) throws {
            let left = CGRect(x: 0, y: 0, width: 0.375, height: 1)
            let page = MoveAndScale(image: photo, crop: left) { _ in }
                .frame(width: 400, height: 700).environment(\.layoutDirection, direction)
            let drawn = try #require(ImageRenderer(content: page).uiImage)
            let middle = try #require(drawn.cgImage?.cropping(to: CGRect(
                x: drawn.size.width * drawn.scale / 2, y: drawn.size.height * drawn.scale / 2, width: 1, height: 1
            )))
            #expect(middle.dataProvider?.data.map { CFDataGetBytePtr($0)[0] } ?? 0 > 200, "its right is drawn")
        }
    }
}
