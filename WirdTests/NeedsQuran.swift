import Foundation
import Testing
import WirdData
import WirdDomain

extension Trait where Self == ConditionTrait {
    /// For what reads the Qurʾān: skipped in a build made without it.
    static var needsQuran: Self {
        .enabled(
            if: Bundle.main.path(forResource: CorpusReader.quranFileName(.english), ofType: "sqlite") != nil,
            "there is no Qurʾān in this build: README.md says how to build it"
        )
    }
}
