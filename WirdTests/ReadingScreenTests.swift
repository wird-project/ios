import Foundation
import SwiftUI
import Testing
@testable import Wird
import WirdDomain
import WirdStore
import WirdUI

@MainActor
struct ReadingScreenTests {
    @Test(.needsQuran) func aNameIsTheTextsFirstLineWhole() throws {
        let app = AppModels.bundledPreview()
        let practices = app.stores.library.shippedPrograms.flatMap(\.practices)
        #expect(!practices.isEmpty)
        for practice in practices {
            let words = try PracticeWords(practice, in: app.corpus, notes: app.stores.notes)
            guard words.origin == .dhikr, let main = words.main else { continue }
            let name = words.name(in: Locale(identifier: "en")).text
            let text = words.lines[main].text
            #expect(!name.isEmpty && text.utf8.starts(with: name.utf8))
            #expect(text.utf8.count == name.utf8.count || text.dropFirst(name.count).first?.isNewline == true)
        }
    }

    @Test func aLineIsReadTheWayOfItsOwnLetters() throws {
        let arabic = try #require(try AppModels.bundledPreview().corpus.reader().dhikr(id: 286)?.arabic)
        #expect(arabic.direction == .rightToLeft)
        #expect("(1) \(arabic)".direction == .rightToLeft)
        #expect("1. My note".direction == .leftToRight)
        #expect("33".direction == .leftToRight)
    }

    @Test(.needsQuran) func onlyAQuranTextOpensInTheMushaf() throws {
        let app = AppModels.bundledPreview()
        let practices = app.stores.library.shippedPrograms.flatMap(\.practices)
        for practice in practices {
            let isQuran = try PracticeWords(practice, in: app.corpus, notes: app.stores.notes)
                .origin == .quran
            #expect((app.corpus.opening(at: practice.selection) != nil) == isQuran)
        }
        #expect(practices.contains { app.corpus.opening(at: $0.selection) != nil })

        let kursi = try #require(app.corpus.opening(at: .quranAyah(ayahID: 2255)))
        #expect(kursi.place.page == 42)
        #expect(kursi.passage == 2255 ... 2255)
        let page = try #require(try app.corpus.reader().mushafPage(42))
        let marks = MushafMarks(lookedUp: kursi.reading.lookedUp)
        #expect(page.ayat.map(\.id).filter { !marks.fades($0, on: page) } == [2255])
        #expect(marks.fades(nil, on: page))
        let another = try #require(try app.corpus.reader().mushafPage(43))
        #expect(another.ayat.allSatisfy { !marks.fades($0.id, on: another) })
    }

    @Test(.needsQuran) func aPassageLeftIsNamedByItsPlace() throws {
        let app = AppModels.bundledPreview(language: .english)
        let english = Locale(identifier: "en")
        func finishing(_ selection: Selection) throws -> String? {
            let practice = Practice(id: .shipped(1), selection: selection, goal: nil, proof: [])
            return try PracticeWords(practice, in: app.corpus, notes: app.stores.notes)
                .finishing(in: english)
        }
        let fatihah = try #require(try app.corpus.reader().surahReference(surahID: 1)).nameSimple
        let baqarah = try #require(try app.corpus.reader().surahReference(surahID: 2)).nameSimple

        #expect(try finishing(.quranAyah(ayahID: 2255)) == "Finish Āyah 255")
        #expect(try finishing(.quranAyahRange(fromAyahID: 2001, toAyahID: 2010)) == "Finish Āyāt 1–10")
        #expect(try finishing(.quranAyahRange(fromAyahID: 2285, toAyahID: 2286)) == "Finish Āyāt 285–286")
        #expect(try finishing(.quranAyahRange(fromAyahID: 1007, toAyahID: 2001)) ==
            "Finish \(fatihah) 7 to \(baqarah) 1")
        #expect(try finishing(.quranSurah(surahID: 2)) == "Finish \(baqarah)")
        #expect(try finishing(.quranSurahRange(startSurahID: 112, count: 3)) == "Finish Sūrahs 112 to 114")
        #expect(try finishing(.quranSurahRange(startSurahID: 113, count: 2)) == "Finish Sūrahs 113 and 114")
        #expect(try finishing(.quranJuz(juzID: 30)) == "Finish Juzʾ 30")
        #expect(try finishing(.quranJuzRange(startJuzID: 1, count: 2)) == "Finish \(fatihah) 1 to \(baqarah) 252")
        #expect(try finishing(.quranHizbRange(startHizbID: 2, count: 2)) == "Finish Āyāt 75–202")
    }

    @Test func aProgramWithNoPracticesIsNotOpened() throws {
        let app = AppModels.bundledPreview()
        let collectionID = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(app.stores.library.addProgram(to: collectionID, name: "Mine", schedule: nil))
        let program = try #require(app.stores.library.ownPrograms.first { $0.id == programID })

        #expect(app.openings.reading(program, as: nil) == nil)
    }
}
