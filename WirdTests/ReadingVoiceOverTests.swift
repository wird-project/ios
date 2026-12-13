import SwiftUI
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore
import WirdUI

extension OnScreen {
    @MainActor
    struct UnreadTextTests {
        @Test func aTextThatDidNotOpenSaysSoAndIsReadAgain() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let practice = try #require(app.stores.library.shippedPrograms.flatMap(\.practices).first {
                $0.selection.corpus == .dhikr
            })
            let page = NavigationStack { TextPage(practice: practice, words: .empty) }
            try await Screen.show(page, in: app) { screen in
                try await screen.stop("This text didn’t open.")
                _ = try await screen.stop("Try Again").accessibilityActivate()
                let isRead = try await comes { !screen.said.contains("This text didn’t open.") }
                #expect(isRead)
                #expect(screen.said.first == "-", "its words stand there")
            }
        }
    }

    /// What VoiceOver stops at on the reading screen.
    @MainActor
    struct ReadingVoiceOverTests {
        @Test func stopsAreInOrderAndNothingIsSaidTwice() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let collection = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
            let id = try #require(app.stores.library.addProgram(to: collection, name: "Mine", schedule: nil))
            let note = try #require(app.stores.notes.create(
                in: nil,
                title: "A title",
                body: "Its body.",
                firstSetNamed: "Notes"
            ))
            app.stores.library.addPractice(to: id, selection: .note(noteID: note), goal: nil)
            app.stores.library.addPractice(to: id, selection: .dhikr(dhikrID: 128), goal: Goal(count: 2, open: false))
            let program = try #require(app.stores.library.ownPrograms.first { $0.id == id })

            let reading = NavigationStack { ReadingScreen(program: program, entry: nil) }
            try await Screen.show(reading, in: app) { screen in
                // The one stop that counts, once it says `words`.
                @MainActor func counter(_ words: String) async throws -> NSObject {
                    try await screen.stop {
                        $0.accessibilityCustomActions?.isEmpty == false && $0.accessibilityLabel?
                            .contains(words) == true
                    }
                }

                let note = try await counter("Not yet complete")
                #expect(screen.stops.prefix(2).map(\.accessibilityLabel) == ["Note", "Its body."])
                #expect(note.accessibilityCustomActions?.map(\.name) == ["Next", "Complete"])

                _ = note.accessibilityActivate()
                let next = try await counter("0 of 2")
                // Touches count nothing for a moment after the list went on.
                try await comes {
                    _ = next.accessibilityActivate()
                    return app.stores.sittings.kept(limit: 1).sittings.first?[program.practices[1].id].count == 1
                }
                let said = try await counter("1 of 2")
                let dhikr = screen.stops
                #expect(said.accessibilityCustomActions?.map(\.name) == ["Next", "Previous", "Complete"])
                #expect(dhikr.firstIndex(of: said) == 2)
                #expect(dhikr.first?.accessibilityLabel?.contains(/\p{Arabic}/) == true)
                #expect(dhikr.filter { $0.accessibilityLabel?.contains("1 of 2") == true } == [said])
                // The list may still be moving to its place.
                let isApart = try await comes {
                    dhikr.prefix(2).allSatisfy { !$0.accessibilityFrame.intersects(said.accessibilityFrame) }
                }
                #expect(isApart)
            }
        }

        /// The stops of a Program of five Practices, the third said three times, in another view than Lines.
        private func show(
            in mode: ReadingMode, _ read: @MainActor (Screen, _ counter: NSObject) async throws -> Void
        ) async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.settings.set(mode.rawValue, forKey: SettingKey.programView)
            let program = try #require(app.stores.library.programs.first { $0.id == .shipped(9501) })
            let reading = NavigationStack { ReadingScreen(program: program, entry: nil) }
            try await Screen.show(reading, in: app) { screen in
                let counter = try await screen.stop {
                    $0.accessibilityCustomActions?.isEmpty == false
                        && $0.accessibilityLabel?.contains("Practice 1 of 5") == true
                }
                try await read(screen, counter)
            }
        }

        @Test func scrollSaysWhichPracticeItIsThenItsWordsThenItsCount() async throws {
            try await show(in: .scroll) { screen, counter in
                #expect(counter.accessibilityCustomActions?.map(\.name) == ["Next", "Complete"])
                #expect(counter.accessibilityHint == "Double-tap to complete")
                #expect(counter.accessibilityUserInputLabels == ["Count"])
                let stops = screen.stops
                let place = try #require(stops.firstIndex {
                    $0.accessibilityLabel == "Practice 1 of 5, Not yet complete"
                })
                let count = try #require(stops.firstIndex(of: counter))
                #expect(stops[place].accessibilityTraits.contains(.header))
                #expect(place < count - 1, "the words stand between, each language a stop")
                #expect(stops[place ..< count].allSatisfy { !$0.accessibilityTraits.contains(.button) })

                _ = counter.accessibilityActivate()
                try await screen.stop { $0.accessibilityLabel == "Practice 1, complete" }
            }
        }

        @Test func pageSaysTheWordsOfItsOwnPageAloneAndCounts() async throws {
            try await show(in: .page) { screen, counter in
                #expect(counter.accessibilityCustomActions?.map(\.name) == ["Next", "Complete"])
                #expect(counter.accessibilityHint == "Double-tap to complete")
                let stops = screen.stops
                let count = try #require(stops.firstIndex(of: counter))
                let words = stops.prefix(count).filter { !$0.accessibilityTraits.contains(.button) }
                let labels = words.map { $0.accessibilityLabel ?? "" }
                #expect(labels.allSatisfy { !$0.contains("Glory is to Him") }, "the next page is not read here")
                #expect(labels.contains { $0.contains(/\p{Arabic}/) }, "VoiceOver stops at \(screen.said)")

                _ = counter.accessibilityActivate()
                try await screen.stop {
                    $0.accessibilityCustomActions?.isEmpty == false
                        && $0.accessibilityLabel?.contains("Practice 2 of 5") == true
                }
            }
        }
    }
}
