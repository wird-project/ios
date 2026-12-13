import Foundation
import Testing
@testable import WirdData
import WirdDomain

enum RepoArtifacts {
    /// The repository root, where the corpus release and the Qurʾān a build from Xcode bundles both live.
    static var repoRoot: URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0 ..< 4 {
            url.deleteLastPathComponent()
        }
        return url
    }

    static func quranURL(_ language: WirdLanguage) -> URL {
        repoRoot.appendingPathComponent("quran/\(CorpusReader.quranFileName(language)).sqlite")
    }

    static var corpusURL: URL {
        repoRoot.appendingPathComponent("Wird/Resources/Corpus/corpus-en.sqlite")
    }

    /// Without the Qurʾān's files it reads the adhkār alone, and the Qurʾān's queries throw.
    static func reader(language: WirdLanguage = .arabic, translation: WirdLanguage? = nil) throws -> CorpusReader {
        let quran = quranURL(translation ?? language).path
        return try CorpusReader(
            language: language, translation: translation ?? language, adhkarPath: corpusURL.path,
            quranPaths: [quran]
        )
    }
}

extension Trait where Self == ConditionTrait {
    /// For what reads the Qurʾān: skipped in a clone without its files.
    static var needsQuran: Self {
        .enabled(
            if: FileManager.default.fileExists(atPath: RepoArtifacts.quranURL(.english).path),
            "there is no Qurʾān in quran/: README.md says how to build it"
        )
    }
}
