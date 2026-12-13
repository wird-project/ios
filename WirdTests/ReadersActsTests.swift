import CoreGraphics
import Foundation
import Testing
import UserNotifications
@testable import Wird
import WirdData
import WirdDomain
import WirdStore
import WirdUI

/// Each act of the reader's is kept, and what the screens read shows it at once.
@MainActor
struct ReadersActsTests {
    private let app = AppModels.bundledPreview(language: .english)

    // MARK: - Notes

    @Test func aNoteIsChanged() throws {
        let (_, note) = try noteInAProgram()
        app.stores.notes.update(note, title: "A title", body: "Other words")
        #expect(app.stores.notes.note(id: note) == NoteText(id: note, title: "A title", body: "Other words"))
    }

    @Test func aNoteIsMovedToTheTopOfAnotherSet() throws {
        let (set, note) = try noteInAProgram()
        let other = app.stores.notes.createSet(name: "Friday")
        let there = try #require(app.stores.notes.create(
            in: other,
            title: "",
            body: "There first",
            firstSetNamed: ""
        ))

        app.stores.notes.move(note, toSet: other)
        #expect(app.stores.notes.notes(in: set).isEmpty)
        #expect(app.stores.notes.notes(in: other).map(\.id) == [note, there])
        #expect(app.stores.notes.set(holding: note)?.id == other)
    }

    @Test func aNoteDeletedLeavesTheProgramsThatReadIt() throws {
        let (set, note) = try noteInAProgram()
        #expect(app.stores.library.ownPrograms(reading: note).count == 1)

        app.stores.notes.delete(note)
        #expect(app.stores.notes.note(id: note) == nil && app.stores.notes.notes(in: set).isEmpty)
        #expect(app.stores.library.ownPrograms.map(\.practices.count) == [0])
    }

    @Test func aSetIsRenamed() throws {
        let (set, note) = try noteInAProgram()
        app.stores.notes.renameSet(set, name: "Travel")
        #expect(app.stores.notes.sets.map(\.name) == ["Travel"])
        #expect(app.stores.notes.notes(in: set).map(\.id) == [note])
    }

    @Test func aSetDeletedTakesItsNotesAndTheirPracticesWithIt() throws {
        let (set, note) = try noteInAProgram()
        #expect(app.stores.notes.deletionReach(ofSet: set) == NoteSetReach(notes: 1, practices: 1))

        app.stores.notes.deleteSet(set)
        #expect(app.stores.notes.sets.isEmpty && app.stores.notes.note(id: note) == nil)
        #expect(app.stores.library.ownPrograms.map(\.practices.count) == [0])
    }

    // MARK: - Collections and Programs

    @Test func aCollectionIsRenamed() throws {
        let id = try #require(app.stores.library.createCollection(name: "Friday", summary: nil))
        app.stores.library.renameCollection(id, name: "Travel", summary: "For the road", colour: .olive)
        #expect(
            app.stores.library.ownCollections
                == [OwnCollection(id: id, name: "Travel", summary: "For the road", position: 0, colour: .olive)]
        )
    }

    @Test func aCollectionDeletedTakesItsProgramsOutOfMyWird() throws {
        let (collection, programs) = try makeCollection(of: ["One", "Two"])
        app.stores.myWird.add(programs[0])

        app.stores.library.deleteCollection(collection)
        #expect(app.stores.library.ownCollections.isEmpty && app.stores.library.ownPrograms.isEmpty)
        #expect(app.stores.library.ownPrograms(in: collection).isEmpty && app.stores.myWird.entries.isEmpty)
    }

    @Test func programsArePutInOrder() throws {
        let (collection, programs) = try makeCollection(of: ["One", "Two", "Three"])
        app.stores.library.reorderPrograms([programs[2], programs[0], programs[1]], in: collection)
        #expect(app.stores.library.ownPrograms(in: collection).map(\.name) == ["Three", "One", "Two"])
    }

    // MARK: - The Qurʾān

    @Test func aBookmarkIsAddedRemovedAndPutBackInItsPlace() {
        let places = app.stores.places
        [2142, 1001, 36001].forEach { places.bookmark($0, true) }
        let added = places.bookmarks
        #expect(Set(added.map(\.ayahID)) == [2142, 1001, 36001])

        places.bookmark(added[1].ayahID, false)
        #expect(places.bookmarks.map(\.id) == [added[0].id, added[2].id])
        places.restoreBookmark(added[1])
        #expect(places.bookmarks.map(\.id) == added.map(\.id))
    }

    @Test(.needsQuran) func aFirstQuranArrivedIsReadEverywhereAtOnce() async {
        var isOnThePhone = false
        let corpus = Corpus(language: .english, standingAt: .loading(0)) { language in
            guard isOnThePhone else { throw CocoaError(.fileNoSuchFile) }
            return try CorpusReader(language: language, translation: language, bundle: .main)
        }
        let app = AppModels.inMemory(corpus)
        #expect(!corpus.hasQuran && corpus.parts == MushafParts())
        #expect(await app.search.prepare().quran.ayat.isEmpty)

        isOnThePhone = true
        corpus.quranArrived()
        #expect(corpus.hasQuran && corpus.parts.ayat.count == 6236)
        #expect(corpus.parts.surahs.count == 114 && corpus.parts.quarters.count == 240)
        #expect(await app.search.prepare().quran.ayat.count == 6236)
    }

    @Test(.needsQuran) func theTranslationIsFoundAfterTheAppsLanguageChanges() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        _ = await AppModels.bundledPreview(language: .arabic, searchFolder: folder).search.prepare()
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).count == 1)
        let english = await AppModels.bundledPreview(language: .english, searchFolder: folder).search.prepare()
        #expect(english.quran.find("rain").hits?.isEmpty == false)
    }

    // MARK: - Settings

    /// The app's own app takes the notifications as it is made.
    @Test func theTestsRunOverAnEmptyApp() {
        #expect(UNUserNotificationCenter.current().delegate == nil)
    }

    @Test func whatOneAppKeepsInItsSettingsIsNotInAnothers() {
        let before = UserDefaults.standard.integer(forKey: SettingKey.foldedJuz)
        app.foldedJuz.toggle(3, in: .juz)

        #expect(app.settings.integer(forKey: SettingKey.foldedJuz) != 0)
        #expect(AppModels.preview().settings.integer(forKey: SettingKey.foldedJuz) == 0)
        #expect(UserDefaults.standard.integer(forKey: SettingKey.foldedJuz) == before)
    }

    @Test func theNotificationIsLeftTheSettingsThatSayWhatItShows() {
        let (settings, notification) = (UserDefaults.ownForPreview(), UserDefaults.ownForPreview())
        settings.set(false, forKey: SettingKey.translation)
        settings.set(3, forKey: SettingKey.foldedJuz)
        notification.set(true, forKey: SettingKey.arabic)

        HeldOpen.share(settings, to: notification)
        #expect(notification.object(forKey: SettingKey.translation) as? Bool == false)
        #expect(notification.object(forKey: SettingKey.arabic) == nil, "one set back is set back there too")
        #expect(notification.object(forKey: SettingKey.foldedJuz) == nil)
    }

    // MARK: - Fixtures

    private static let daily = Schedule(
        resets: .daily,
        daily: DailyWindow(
            from: AnchoredTime(anchor: .isha, offsetMinutes: 0), until: AnchoredTime(anchor: .fajr, offsetMinutes: 0)
        )
    )

    private func noteInAProgram() throws -> (set: UUID, note: UUID) {
        let set = app.stores.notes.createSet(name: "Things to keep")
        let note = try #require(app.stores.notes.create(in: set, title: "", body: "Mine", firstSetNamed: ""))
        let (_, programs) = try makeCollection(of: ["Reads it"])
        app.stores.library.addPractice(to: programs[0], selection: .note(noteID: note), goal: nil)
        return (set, note)
    }

    private func makeCollection(of names: [String]) throws -> (id: ContentID, programs: [ContentID]) {
        let id = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
        return try (
            id,
            names.map { try #require(app.stores.library.addProgram(to: id, name: $0, schedule: Self.daily)) }
        )
    }
}
