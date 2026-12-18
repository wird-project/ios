import CoreGraphics
import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore
import WirdUI

@MainActor
struct AppModelsTests {
    private static let english = Locale(identifier: "en")

    @Test func theProviderAnswersWithTheProgramsOfTheCorpusAndTheReadersOwn() throws {
        let app = AppModels.bundledPreview()
        let collectionID = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(app.stores.library.addProgram(to: collectionID, name: "Mine", schedule: nil))

        let shipped = app.stores.library.shippedPrograms
        let all = app.stores.library.programs

        #expect(
            shipped.allSatisfy { $0.id.shippedID != nil },
            "the shipped catalog never carries the reader's own work"
        )
        #expect(all.count == shipped.count + 1)
        #expect(all.contains { $0.id == programID })
    }

    @Test func aDuplicateIsTheReadersOwnProgramAndTakesTheShippedOnesPlace() throws {
        let app = AppModels.bundledPreview()
        let shipped = try #require(app.stores.library.shippedPrograms.first { program in
            !program.isUntimed && program.practices.contains { !$0.proof.isEmpty }
        })
        let entry = app.stores.myWird.add(shipped.id, reminder: Reminder(first: -10))
        let library = app.stores.library
        let copyID = try #require(library.keep(library.draft(copying: shipped, named: "My own"), in: Self.english))

        let copy = try #require(app.stores.library.ownPrograms.first)
        #expect(copy.id == copyID && copy.name == "My own" && copy.sourceID == shipped.id)
        #expect(copy.schedule == shipped.schedule)
        #expect(copy.practices.map(\.selection) == shipped.practices.map(\.selection))
        #expect(copy.practices.map(\.goal) == shipped.practices.map(\.goal))
        #expect(copy.practices.allSatisfy { $0.proof.isEmpty && $0.id.ownID != nil })
        #expect(app.stores.library.collection(of: copy)?.id == shipped.collectionID)

        #expect(app.stores.myWird.entries.map(\.id) == [entry.id])
        #expect(app.stores.myWird.entries.first?.programID == copyID)
        #expect(app.stores.myWird.entries.first?.reminder == Reminder(first: -10))
        #expect(library.ownCollections.map(\.name) == ["My Programs"])
    }

    @Test func whatAnOlderVersionKeptInTheSettingsLeavesThem() throws {
        let database = try UserDatabase(inMemory: true, logger: StoreLog())
        let stores = UserStores(database: database) { ShippedLibrary(collections: [], programs: []) }
        let mine = try #require(stores.library.createCollection(name: "Mine", summary: nil))
        let left = try #require(stores.library.addProgram(to: mine, name: "", schedule: nil))
        let kept = try #require(stores.library.addProgram(to: mine, name: "Kept", schedule: nil))
        let settings = UserDefaults.ownForPreview()
        settings.set(left.identifierToken, forKey: SettingKey.unsavedProgram)
        settings.set([kept.identifierToken], forKey: SettingKey.openedShares)
        stores.myWird.add(kept)

        AppLaunch.takeOver(settings, into: stores)

        #expect(stores.library.ownPrograms.map(\.id) == [kept])
        #expect(stores.myWird.entries.map(\.isShareOpened) == [true])
        #expect(settings.string(forKey: SettingKey.unsavedProgram) == nil)
        #expect(settings.stringArray(forKey: SettingKey.openedShares) == nil)
    }

    @Test func onlyANewInstallReadsTheQuranFreelyOnLinen() {
        let new = UserDefaults.ownForPreview()
        AppLaunch.startNew(new)
        #expect(new.string(forKey: SettingKey.freeGround).flatMap(ReadingGround.init) == .colour(.linen))
        #expect(new.string(forKey: SettingKey.ground) == nil, "a Program still opens on its picture")

        let inUse = UserDefaults.ownForPreview()
        inUse.set(FirstOpenStep.done.rawValue, forKey: SettingKey.firstOpen)
        AppLaunch.startNew(inUse)
        #expect(inUse.string(forKey: SettingKey.freeGround) == nil)
    }

    @Test(arguments: [WirdLanguage.english, .arabic]) func aProgramWithNoNameGoesByItsFirstPracticesWords(
        in language: WirdLanguage
    ) throws {
        let app = AppModels.bundledPreview(language: language)
        let library = app.stores.library
        let dhikr = try #require(library.shippedPrograms.flatMap(\.practices).first { $0.selection.corpus != .quran })
        library.keep(ProgramDraft(in: nil, holding: [dhikr.copied]), in: language.locale)
        library.keep(ProgramDraft(in: nil), in: language.locale)

        let words = app.corpus.words(of: dhikr, notes: app.stores.notes).name(in: language.locale)
        let names = library.ownPrograms.map { $0.name(in: language.locale) }
        #expect(names == [words.text, String(localized: "Untitled Program", locale: language.locale)])
        #expect(library.ownPrograms[0].display(arabicUI: language == .arabic)?.isArabic == words.isArabic)
    }

    @Test func aProgramWithNoSetTimeTakesNeitherHoursNorAReminder() throws {
        let app = AppModels.bundledPreview()
        let programs = app.stores.library.shippedPrograms
        let untimed = try #require(programs.first { $0.isUntimed })
        let timed = try #require(programs.first { !$0.isUntimed })
        app.stores.myWird.add(untimed.id)
        app.stores.myWird.add(timed.id)

        app.stores.myWird.keepTimeAndReminder(of: app.stores.myWird.programs.map { entry in
            var entry = entry
            entry.entry.time = Self.hours
            entry.entry.reminder = Reminder(first: 0)
            return entry
        })

        #expect(app.stores.myWird.entries.map(\.time) == [nil, Self.hours])
        #expect(app.stores.myWird.entries.map(\.reminder) == [nil, Reminder(first: 0)])
    }

    @Test func rearrangingMyWirdLeavesThePrescribedOrderAlone() {
        let app = AppModels.bundledPreview()
        let shipped = app.stores.library.shippedPrograms
        shipped.prefix(3).forEach { app.stores.myWird.add($0.id) }
        let wird = app.stores.myWird.programs

        app.stores.myWird.keep([wird[2], wird[0], wird[1]])

        #expect(app.stores.myWird.entries.map(\.programID) == [shipped[2].id, shipped[0].id, shipped[1].id])
        #expect(app.stores.library.shippedPrograms == shipped)
    }

    @Test func aReorderedSetSurvivesAndTheScreenReadsItBack() {
        let app = AppModels.bundledPreview(language: .english)
        let first = app.stores.notes.createSet(name: "Things to keep")
        let second = app.stores.notes.createSet(name: "Friday")
        let third = app.stores.notes.createSet(name: "")

        #expect(
            app.stores.notes.sets.map(\.id) == [first, second, third],
            "a new Set arrived somewhere other than the end, so the reorder below starts from an order nobody set"
        )

        app.stores.notes.arrange([(third, []), (first, []), (second, [])])

        #expect(
            app.stores.notes.sets.map(\.id) == [third, first, second],
            """
            the Sets came back in \(app.stores.notes.sets.map(\.name)) — the reader moved a Set and the \
            screen kept drawing the old order, so the move reached nothing they can see
            """
        )
    }

    private static let hours = DailyWindow(
        from: AnchoredTime(anchor: .isha, offsetMinutes: 30), until: AnchoredTime(anchor: .fajr, offsetMinutes: 0)
    )
}
