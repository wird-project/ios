import Foundation
import GRDB
import Testing
@testable import WirdData
import WirdDomain

/// What is read of the compilations: their Collections, Programs, adhkār and proofs.
struct CorpusReaderTests {
    @Test func corpusInfoReadsTheReleaseAndTheMushaf() throws {
        let info = try Fixture.make().reader().corpusInfo()
        #expect(info.corpusRelease == "4")
        #expect(info.quranEdition == "AR_EDITION")
        #expect(info.quranTranslation == "Fixture Translation")
        #expect(info.quranBuiltAt == "2026-12-11")
        #expect(info.dhikrUnits == 2)
        #expect(info.hadithUnits == 2)
    }

    @Test func corpusInfoNamesEachCorpus() throws {
        let corpora = try Fixture.make().reader().corpusInfo().corpora

        #expect(corpora.keys.sorted { $0.rawValue < $1.rawValue } == [.dhikr, .quran])
        #expect(corpora[.dhikr]?.name == "Adhkar")
        #expect(try Array(#require(corpora[.dhikr]?.arabicName).utf8) == Array(combiningMarkSample.utf8))
        #expect(corpora[.quran]?.name == "The Qur'an")
        #expect(corpora[.quran]?.arabicName == "AR_QURAN")
    }

    @Test func collectionsComeInTheirOrder() throws {
        let collections = try Fixture.make().reader().collections()
        #expect(collections.map(\.id) == [1, 5])
        let arabic = collections[0]
        #expect(arabic.name == "AR")
        #expect(arabic.nameMeaning == "AR_MEANING")
        #expect(arabic.author == "AR_AUTHOR")
        #expect(arabic.summary == "AR_DESCRIPTION")
        #expect(arabic.colour == "henna")

        let identity = try Fixture.make().reader(language: .english).collections()[0]
        #expect(identity.nameMeaning == "Meaning")
        #expect(identity.author == "Author")
        #expect(identity.summary == "Description")
        #expect(identity.name == "Fixture")
        #expect(identity.arabicName == "AR")
        #expect(identity.latinName == "Fixture")
        #expect(identity.display(arabicUI: true)?.text == "AR")
        #expect(identity.display(arabicUI: true)?.isArabic == true)
        #expect(identity.display(arabicUI: false)?.text == "Fixture")
        #expect(identity.display(arabicUI: false)?.isArabic == false)
    }

    @Test func programsDecodeAndSortByPositionInTheirCollection() throws {
        let programs = try Fixture.make().reader().programs()
        #expect(programs.map(\.id) == [.shipped(2), .shipped(1), .shipped(3), .shipped(4)])
        #expect(programs.map(\.collectionID) == [1, 1, 1, 5])
        #expect(programs.map(\.picture) == ["PICTURE_2", "PICTURE_1", "PICTURE_1", "PICTURE_1"])
        #expect(programs[0].practices.map(\.id) == [.shipped(21), .shipped(22)])
        #expect(programs[0].practices[0].selection == .dhikr(dhikrID: 15))
        #expect(programs[0].practices[0].goal == Goal(count: 3, open: true))
        #expect(programs[0].practices[0].proof == [19])
        #expect(programs[0].practices[1].goal == nil)
        #expect(programs[2].isUntimed)
        #expect(programs[1].practices[0].selection == .quranAyahRange(fromAyahID: 3190, toAyahID: 3200))
        #expect(programs[1].practices[0].proof.isEmpty)
        #expect(programs[1].schedule?.daily?.until == AnchoredTime(anchor: .maghrib, offsetMinutes: -5))
    }

    @Test func programsAreNamedInTheLanguageOfTheCorpusBesideTheArabic() throws {
        let fixture = try Fixture.make()
        let arabic = try fixture.reader(language: .arabic).programs()[0]
        #expect(arabic.name == "AR1")
        #expect(arabic.arabicName == "AR1")
        let english = try fixture.reader(language: .english).programs()[0]
        #expect(english.name == "First")
        #expect(english.arabicName == "AR1")
    }

    @Test func dhikrJoinReturnsArabicTranslationAndTransliteration() throws {
        let dhikr = try #require(try Fixture.make().reader().dhikr(id: 15))
        #expect(dhikr.id == 15)
        #expect(dhikr.translation == "TRANSLATION_EN")
        #expect(dhikr.transliteration == "TRANSLITERATION")
    }

    @Test func dhikrTextIsByteFaithful() throws {
        let dhikr = try #require(try Fixture.make().reader().dhikr(id: 15))
        #expect(Array(dhikr.arabic.utf8) == Array(combiningMarkSample.utf8))
    }

    @Test func everyDhikrComesInTheBooksOrder() throws {
        #expect(try Fixture.make().reader().adhkar().map(\.id) == [15, 16])
    }

    @Test func missingDhikrReturnsNil() throws {
        #expect(try Fixture.make().reader().dhikr(id: 9999) == nil)
    }

    @Test func proofResolvesInOrder() throws {
        let reader = try Fixture.make().reader()

        let resolved = try reader.hadith(ids: [19, 7])
        #expect(resolved.map(\.id) == [19, 7])
        #expect(resolved.allSatisfy { !$0.matn.isEmpty })
        #expect(resolved[0].reference == "REF_19_AR")
        #expect(resolved[1].reference == "REF_7", "with no Arabic reference, the English one")
        #expect(try Fixture.make().reader(language: .english).hadith(ids: [19]).map(\.reference) == ["REF_19"])

        #expect(Array(resolved[0].matn.utf8) == Array(combiningMarkSample.utf8))

        #expect(try reader.hadith(ids: [19, 9999, 7]).map(\.id) == [19, 7])
        #expect(try reader.hadith(ids: []).isEmpty)
    }

    @Test func noteBackedDhikrHasProvenance() throws {
        let provenance = try Fixture.make().reader().dhikrProvenance(dhikrID: 16)
        #expect(provenance.note == "NOTE_AR")
        #expect(provenance.citations.map(\.position) == [1, 2])
        #expect(provenance.citations.map(\.citation) == ["CITATION_AR_1", "CITATION_AR_2"])

        let english = try Fixture.make().reader(language: .english).dhikrProvenance(dhikrID: 16)
        #expect(english.citations.map(\.citation) == ["CITATION_1", "CITATION_2"])
        #expect(
            try Fixture.make().reader().dhikrProvenance(dhikrID: 17).citations.map(\.citation) == ["ONLY_EN"],
            "with no Arabic citation, the English ones"
        )
    }

    @Test func hadithBackedDhikrHasNoNoteProvenance() throws {
        let provenance = try Fixture.make().reader().dhikrProvenance(dhikrID: 15)
        #expect(provenance == DhikrProvenance(note: nil, citations: [], hadithIDs: [7, 19]))
    }

    @Test func theTwoLanguageAxesAreIndependent() throws {
        let fixture = try Fixture.make()

        let englishTranslation = try fixture.reader(language: .arabic, translation: .english)
        #expect(try englishTranslation.dhikr(id: 15)?.translation == "TRANSLATION_EN")
        #expect(try englishTranslation.dhikrProvenance(dhikrID: 16).note == "NOTE_AR")

        let noTranslation = try fixture.reader(language: .arabic, translation: nil)
        let dhikr = try #require(try noTranslation.dhikr(id: 15))
        #expect(dhikr.translation == nil)
        #expect(Array(dhikr.arabic.utf8) == Array(combiningMarkSample.utf8))
        #expect(try noTranslation.dhikrProvenance(dhikrID: 16).note == "NOTE_AR")

        let inEnglish = try fixture.reader(language: .english, translation: .arabic)
        #expect(inEnglish.language == .english)
        #expect(try inEnglish.dhikrProvenance(dhikrID: 16).note == "NOTE_EN")
        #expect(try inEnglish.dhikr(id: 15)?.translation == nil)
    }
}
