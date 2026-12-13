import Foundation
import Testing
import WirdData
import WirdDomain

/// The app carries a corpus and, in a Debug build, a Qurʾān. What they must hold is tested in `WirdDataTests`.
struct BundledCorpusTests {
    @Test func theBundledCopyIsTheBuiltCorpusWithItsBuildMetadata() throws {
        let reader = try CorpusReader(language: .arabic, translation: .arabic, bundle: .main)
        let programs = try reader.programs()

        #expect(!programs.isEmpty && programs.allSatisfy { !$0.practices.isEmpty })

        let info = try reader.corpusInfo()
        #expect(!info.corpusRelease.isEmpty)
        #expect(info.dhikrUnits > 0)
        #expect(info.hadithUnits > 0)
    }

    @Test(.needsQuran) func theBundledQuranNamesItsEdition() throws {
        let reader = try CorpusReader(language: .arabic, translation: .arabic, bundle: .main)
        #expect(try !reader.corpusInfo().quranEdition.isEmpty)
    }
}
