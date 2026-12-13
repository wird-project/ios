import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// What the first open was told, and what it keeps at its end.
@MainActor
struct FirstOpenChoicesTests {
    private let app = AppModels.bundledPreview(language: .english)
    private let locale = Locale(identifier: "en")

    private var shipped: [Program] { app.stores.library.shippedPrograms }

    @Test func itBeginsWithMorningAndEveningAndComesBackAsItWasLeft() {
        #expect(FirstOpenChoices(nil).programs == [2701, 2702] && FirstOpenChoices(Data([1])) == FirstOpenChoices())

        var choices = FirstOpenChoices()
        (choices.programs, choices.quran, choices.quiet) = ([2502], Share(amount: 2, unit: .pages), [2502])
        choices.isQuranQuiet = true
        #expect(FirstOpenChoices(choices.kept) == choices)
    }

    @Test func onlyWhatHasATimeCanBeReminded() {
        var choices = FirstOpenChoices()
        choices.programs = [1001]
        #expect(!choices.isEmpty && !choices.isTimed(among: shipped) && !choices.reminds(among: shipped))
        choices.programs = [2702, 1001, 2701]
        #expect(choices.timed(among: shipped).map(\.id) == [.shipped(2701), .shipped(2702)])
        #expect(choices.reminds(among: shipped))
        choices.quiet = [2701, 2702]
        #expect(choices.isTimed(among: shipped) && !choices.reminds(among: shipped))
        choices.quran = Share(amount: 1, unit: .juz)
        #expect(choices.reminds(among: shipped))
    }

    @Test func itKeepsTheReadingFirstThenTheProgramsInTheirOrderAndRemindsWhatWasLeftOn() throws {
        var choices = FirstOpenChoices()
        (choices.programs, choices.quran, choices.quiet) = ([2702, 1001, 2701], Share(amount: 1, unit: .hizb), [2702])
        choices.keep(in: app.stores.library, and: app.stores.myWird, reminding: true, locale: locale)

        let kept = app.stores.myWird.programs
        let reading = try #require(kept.first)
        #expect(reading.program.sharedPractice?.share == Share(amount: 1, unit: .hizb))
        #expect(reading.program.name == "Qur’an reading" && reading.entry.reminder == Reminder(first: 0))
        #expect(kept.dropFirst().map(\.program.id) == shipped.map(\.id)
            .filter(kept.dropFirst().map(\.program.id).contains))
        let reminded = kept.dropFirst().filter { $0.entry.reminder != nil }
        #expect(kept.count == 4 && reminded.map(\.program.id) == [.shipped(2701)])
    }

    @Test func aReadingMadeBeforeTheAppWasClosedIsNotMadeAgain() {
        var choices = FirstOpenChoices()
        choices.quran = Share(amount: 1, unit: .hizb)
        for _ in 1 ... 2 {
            choices.keep(in: app.stores.library, and: app.stores.myWird, reminding: true, locale: locale)
        }
        #expect(app.stores.library.ownPrograms.count == 1)
        #expect(app.stores.myWird.entries.count == 3)

        choices.quran = Share(amount: 2, unit: .hizb)
        choices.keep(in: app.stores.library, and: app.stores.myWird, reminding: true, locale: locale)
        #expect(app.stores.library.ownPrograms.count == 2 && app.stores.myWird.entries.count == 4)
    }

    @Test func whatIsThereAlreadyStaysAndNothingIsRemindedWherePermissionIsNotGiven() {
        let before = app.stores.myWird.add(.shipped(2701), reminder: Reminder(first: -15))
        FirstOpenChoices().keep(
            in: app.stores.library, and: app.stores.myWird, reminding: false, locale: locale
        )
        #expect(app.stores.myWird.entries.map(\.programID) == [.shipped(2701), .shipped(2702)])
        #expect(app.stores.myWird.entries.map(\.reminder) == [Reminder(first: -15), nil])
        #expect(app.stores.myWird.entries.first?.id == before.id)
    }
}
