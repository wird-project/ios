import XCTest

extension XCTestCase {
    /// For what reads the Qurʾān: skips it in a clone without its files.
    func needsQuran() throws {
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        try XCTSkipUnless(
            FileManager.default.fileExists(atPath: repo.appending(path: "quran/quran-en.sqlite").path),
            "there is no Qurʾān in quran/: README.md says how to build it"
        )
    }
}
