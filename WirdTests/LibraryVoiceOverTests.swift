import SwiftUI
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore

extension OnScreen {
    /// What VoiceOver stops at in the Library.
    @MainActor
    struct LibraryVoiceOverTests {
        @Test(.needsQuran) func eachStepOfMakingAProgramIsSaidInItsOrder() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let own = try #require(app.stores.library.createCollection(name: "Friday", summary: nil))
            let morning = try #require(app.stores.library.programs.first { $0.id == .shipped(2701) })
            let dhikr = try #require(morning.practices.first { $0.selection.corpus != .quran })
            let words = try PracticeWords(dhikr, in: app.corpus, notes: app.stores.notes)
            let making = Making(isReading: false, collection: own) { _ in }
            let reading = Making(isReading: true, collection: own) { _ in }
            try await say([
                (AnyView(NavigationStack { NewProgramPage(collection: own) { _ in } }), [
                    "Choose what to add [h]",
                    """
                    A Qur’an Reading, All of it or a part, read whole each time or a share at a time., The \
                    whole Qur’an in Ramadan, A juzʾ a day [b]
                    """,
                    """
                    One Dhikr or Duʿāʾ, A single text, said once or counted., Seeking forgiveness, 100 a day, \
                    Blessings on the Prophet, on Friday, A duʿāʾ for rain [b]
                    """,
                    """
                    Several Adhkar, Āyāt, adhkar and your own Notes, one after the other, in your order., A \
                    journey, Āyat al-Kursī and the last three sūrahs [b]
                    """,
                    "It is kept in the Collection “Friday”.",
                ]),
                (AnyView(NavigationStack {
                    AddPractice(program: "", held: [], add: { _ in }).environment(\.making, making)
                }), [
                    "Step 1 of 3, Choose a dhikr or duʿāʾ [h]", "One text: a dhikr, an āyah, or your own words.",
                    "The Qur’an, An āyah or a few, said as a dhikr [b]",
                ]),
                (AnyView(NavigationStack {
                    QuranList(held: [], add: { _ in }).environment(\.making, reading)
                }), [
                    "Step 1 of 3, Choose what to read [h]", "All of it, a juzʾ, a ḥizb or a sūrah.",
                    "The Whole Qur’an, 114 sūrahs, 30 juzʾ, 604 pages [b]",
                ]),
                (AnyView(NavigationStack { LastStep(dhikr, words: words, making: making) }), [
                    "Step 3 of 3, Choose when to say it [h]", "At set times, or whenever you like.", "-", "Name",
                ]),
            ], in: app)
        }

        @Test(.needsQuran) func eachPageIsSaidInItsOrderAndTheFieldsAreNamed() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let own = try #require(app.stores.library.createCollection(name: "Friday", summary: nil))
            let shipped = try #require(try app.corpus.reader().collections().first)
            let morning = try #require(app.stores.library.programs.first { $0.id == .shipped(2701) })
            let draft = ProgramDraft(changing: morning, in: own, isInMyWird: false)
            try await say([
                (AnyView(LibraryView()), [
                    "My Collections, Programs you put together [b]",
                    "My Notes, Your own words, to read in a Program [b]",
                    "Wird Collections [h]", "Programs from the books, ready to read", "Day & Night, al-Qaḥṭānī [b]",
                    "Prayer, al-Qaḥṭānī [b]",
                ]),
                (AnyView(NavigationStack { CollectionView(id: .shipped(shipped.id)) }), [
                    "Day & Night, al-Qaḥṭānī [h]", "Programs, 7 [h]",
                ]),
                (AnyView(NavigationStack { CollectionView(id: own) }), [
                    "Friday, Private [h]", "Programs [h]", "No Programs [h]", "Your Programs appear here.",
                ]),
                (AnyView(EditCollectionSheet()), ["Name", "Description", "Rosewood [b]"]),
                (AnyView(NavigationStack { ProgramView(id: .shipped(2701)) }), [
                    "Morning [h]", "Day & Night", "Every day, From Fajr until Dhuhr",
                    "In My Wird, Add it to show it at its time [b]", "Read [b]",
                    "Practices, \(morning.practices.count) [h]", "1, Al-Baqarah 255, Qur’an [b]",
                ]),
                (AnyView(PictureSheet(draft: draft, choose: { _, _ in })), [
                    "Add Photo [b]", "Dunes before sunrise [b]", "An orchard in dew [b]",
                ]),
            ], in: app)
        }

        private func say(_ pages: [(AnyView, [String])], in app: AppModels) async throws {
            for (view, said) in pages {
                try await Screen.show(view, in: app) { try await $0.says(said) }
            }
        }

        @Test func theLibrarysFieldIsNamedAndNoStopIsWithoutAName() async throws {
            try await Screen.show(LibraryView(), in: .bundledPreview(language: .english)) { screen in
                try await screen.stop { $0 is UITextInput && $0.accessibilityLabel == "Search Library" }
                #expect(!screen.said.contains("none"))
            }
        }

        @Test func theSearchPageHasNoStopWithoutAName() async throws {
            try await Screen.show(SearchView(), in: .bundledPreview(language: .english)) { screen in
                try await screen.stop("Programs and texts")
                #expect(!screen.said.contains("none"))
            }
        }

        @Test func theNotesAndANoteAreSaidInTheirOrder() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let set = app.stores.notes.createSet(name: "Intentions")
            let note = try #require(app.stores.notes.create(
                in: set,
                title: "Patience",
                body: "Be patient.\n\nAnd again.",
                firstSetNamed: ""
            ))
            try await Screen.show(NavigationStack { NotesView() }, in: app) { screen in
                try await screen.says([
                    "Intentions [h]", "More [b]", "Patience, Be patient. [b]", "New Note in Intentions [b]",
                ])
                // The order within the bar is iOS's own, and its title moves as the bar lays itself out.
                for item in ["New Note", "Edit", "Search My Notes"] {
                    try await screen.stop(item)
                }
            }
            try await Screen.show(NavigationStack { NoteScreen(note: note) }, in: app) { screen in
                try await screen.says([
                    "Your Note, in “Intentions”", "Patience [h]", "Be patient.", "And again.", "More [b]", "Edit [b]",
                ])
            }
        }

        @Test func yourPhotoIsAdjustedAndRemovedByItsActions() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let jpeg = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30))
                .jpegData(withCompressionQuality: 0.8) {
                    UIColor.systemTeal.setFill()
                    $0.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
                }
            var draft = ProgramDraft(in: nil)
            draft.photo = ProgramPhoto(data: jpeg, crop: CGRect(x: 0.1, y: 0, width: 0.75, height: 1))
            try await Screen.show(PictureSheet(draft: draft) { _, _ in }, in: app) { screen in
                let photo = try await screen.stop("Your Photo")
                #expect(photo.accessibilityCustomActions?.map(\.name) == ["Adjust…", "Remove"])
            }
        }

        @Test(.needsQuran) func aPracticeIsAddedToAProgramAndCopiedByItsActions() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let page = NavigationStack { ProgramView(id: .shipped(2701)) }
            try await Screen.show(page, in: app) { screen in
                let row = try await screen.stop("1, Al-Baqarah 255, Qur’an")
                #expect(row.accessibilityCustomActions?.map(\.name) == ["Add to a Program…", "Copy"])
            }
        }

        @Test func eachProgramInAddProgramIsOneSwitchAndItsHoldIsGoToProgram() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let waking = try #require(app.stores.library.programs.first { $0.name == "Waking" })
            app.stores.myWird.add(waking.id)
            try await Screen.show(NavigationStack { AddProgramView {} }, in: app) { screen in
                @MainActor func row(_ name: String) async throws -> NSObject {
                    try await screen.stop { $0.accessibilityLabel?.hasPrefix(name) == true }
                }
                @MainActor func said(_ name: String) async throws -> [String] {
                    let row = try await row(name)
                    return [row.accessibilityLabel ?? "", row.accessibilityValue ?? ""]
                        + (row.accessibilityCustomActions ?? []).map(\.name)
                }

                #expect(try await said("New Program") == ["New Program", ""])
                #expect(try await said("Waking") == ["Waking, From Fajr until sunrise", "1", "Go to Program"])
                #expect(try await said("Morning") == ["Morning, From Fajr until Dhuhr", "0", "Go to Program"])
                _ = try await row("Morning").accessibilityActivate()
                try await screen.stop {
                    $0.accessibilityLabel?.hasPrefix("Morning") == true && $0.accessibilityValue == "1"
                }
                #expect(app.stores.myWird.entries.last?.programID == .shipped(2701))
                #expect(
                    app.stores.myWird.entries.last?.reminder?.first == 0,
                    "a timed Program starts with its reminder on"
                )
            }
        }

        @Test func theWhenPageSaysEachPartAndWhatIsChosen() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let fajr = AnchoredTime(anchor: .fajr, offsetMinutes: 0)
            let custom = Schedule(
                resets: .daily, daily: DailyWindow(from: fajr, until: AnchoredTime(anchor: .maghrib, offsetMinutes: 0)),
                weekly: WeeklyDays(days: [.fri]), monthly: MonthlyHijriDays(hijriDays: [13])
            )
            let ramadan = Schedule(resets: .yearly, daily: nil, yearly: YearlyHijriMonths(hijriMonths: [.ramadan]))
            let pages: [(Schedule, [String])] = [
                (custom, [
                    "Days, Custom [b]", "Days of the Week, Fridays [h]", "Sunday [b]", "Monday [b]", "Tuesday [b]",
                    "Wednesday [b]", "Thursday [b]", "Friday [b] [s]", "Saturday [b]",
                    "Days of the Hijri Month, 13th [h]",
                    "1 [b]",
                ]),
                (ramadan, [
                    "Days, Every Day of Ramadan [b]", "All Day [b]", "Starts Over, Every Year [b]",
                ]),
            ]
            for (schedule, said) in pages {
                let page = NavigationStack {
                    WhenPage(schedule: .constant(schedule), next: "Next: soon.", readsInShares: false)
                }
                try await Screen.show(page, in: app) { screen in
                    try await screen.says(said)
                    #expect(!screen.said.contains("none"), "every stop says something")
                }
            }
        }
    }
}
