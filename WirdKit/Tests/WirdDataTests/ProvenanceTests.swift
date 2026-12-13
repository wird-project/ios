import Foundation
import Testing
import WirdData
import WirdDomain

private let narration = HadithText(
    id: 1,
    matn: combiningMarkSample,
    reference: "Muslim 1/414."
)

private let citations = [
    DhikrCitation(position: 0, citation: "first"),
    DhikrCitation(position: 1, citation: "second"),
]

struct PracticeSourceTests {
    private func resolve(
        _ selection: Selection, proof: [Int], provenance: DhikrProvenance = .none
    ) throws -> PracticeSource {
        try PracticeSource.resolve(
            Practice(id: .shipped(1), selection: selection, goal: nil, proof: proof),
            using: StubReader(hadithRows: [1: narration], provenance: provenance)
        )
    }

    @Test func aProofIsItsHadithByteForByteWithTheWorksNamedBesideIt() throws {
        let source = try resolve(
            .dhikr(dhikrID: 15), proof: [1], provenance: DhikrProvenance(note: nil, citations: citations)
        )
        #expect(source == PracticeSource(hadith: [narration], citations: citations))
        #expect(source.hadith.first.map { Array($0.matn.utf8) } == Array(combiningMarkSample.utf8))
    }

    @Test func aDhikrInAProgramOfTheReadersOwnBringsTheHadithRecordedAgainstIt() throws {
        let source = try resolve(
            .dhikr(dhikrID: 15), proof: [], provenance: DhikrProvenance(note: nil, citations: [], hadithIDs: [1])
        )
        #expect(source.hadith == [narration])
    }

    @Test func nothingRecordedIsNothingShown() throws {
        #expect(try resolve(.dhikr(dhikrID: 15), proof: [999]) == .none)
        #expect(try resolve(.quranAyah(ayahID: 2255), proof: [], provenance: DhikrProvenance(
            note: nil, citations: citations, hadithIDs: [1]
        )) == .none)
    }
}

struct ProvenanceCorpusTests {
    @Test func everyShippedPracticeResolvesTheSourceItsProofAndUnitCarry() throws {
        let reader = try RepoArtifacts.reader()
        var checked = 0
        var marked = 0

        for practice in try reader.programs().flatMap(\.practices) {
            let token = practice.id.identifierToken
            let source = try PracticeSource.resolve(practice, using: reader)
            #expect(source.hadith.map(\.id) == practice.proof, "Practice \(token) lost a proof id")
            for narration in source.hadith {
                #expect(!narration.matn.isEmpty, "hadith \(narration.id) carries no matn")
                #expect(!narration.work.title.isEmpty, "hadith \(narration.id) names no work")
            }
            if case let .dhikr(dhikrID) = practice.selection {
                #expect(
                    !source.hadith.isEmpty || !source.citations.isEmpty,
                    "dhikr Practice \(token) has neither a hadith nor a work, so its Source would be empty"
                )
                let words = try reader.dhikr(id: dhikrID)?.arabic ?? ""
                marked += source.hadith.count { !$0.places(of: words).isEmpty }
            }
            checked += 1
        }
        #expect(checked > 0, "no Practice was reached — a loop that checks nothing passes")
        #expect(marked > 100, "a dhikr is no longer found in the hadith that carry it")
    }
}

struct HadithTextTests {
    private func hadith(_ matn: String, _ reference: String) -> HadithText {
        HadithText(id: 1, matn: matn, reference: reference)
    }

    @Test func theWorkAndItsNumberStandApartFromTheCollectionsReference() {
        let muslim = hadith("", "Sahih Muslim 2691 (Muslim 4/2071)")
        #expect(muslim.work == ("Sahih Muslim", "2691"))
        #expect(muslim.collectionReference == "Muslim 4/2071")
        #expect(hadith("", "Musnad 3514, 5/ 459").collectionReference == nil)
    }

    @Test func wordsAreFoundWhateverTheirVowelsAndNeverWhereAnyDiffers() {
        let letter = "\u{0628}", kasra = "\u{0650}", tatweel = "\u{0640}", alef = "\u{0627}", hamza = "\u{0623}"
        let matn = "\(letter)\(kasra)\(letter) \(hamza)\(letter), \(letter)"
        let found = hadith(matn, "").places(of: "\(letter)\(tatweel)\(letter) \(alef)\(letter)")
        #expect(found.map { String(matn[$0]) } == ["\(letter)\(kasra)\(letter) \(hamza)\(letter)"])
        #expect(hadith(matn, "").places(of: "\(letter)\(letter) \(letter)").isEmpty)
    }
}
