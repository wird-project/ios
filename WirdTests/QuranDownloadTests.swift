import CryptoKit
import DeviceCheck
import Foundation
import os
import Testing
@testable import Wird
import WirdData
import WirdDomain
import WirdUI

/// A downloaded Qurʾān is kept only when its bytes and its format are the ones the Worker named.
struct QuranManifestTests {
    private func manifest(format: Int = CorpusReader.quranFormat) throws -> QuranManifest {
        try .naming(Data(contentsOf: .bundledQuran), format: format)
    }

    @Test(.needsQuran) func aFileWhoseBytesAndFormatMatchPasses() throws {
        try manifest().verify(.bundledQuran)
    }

    @Test(.needsQuran) func aFileWithOtherBytesIsRefused() throws {
        var other = try manifest()
        other.sha256 = String(repeating: "0", count: 64)
        #expect(throws: QuranServer.Failure.self) { try other.verify(.bundledQuran) }
    }

    @Test(.needsQuran) func aFileInAnotherFormatIsRefused() throws {
        let other = try manifest(format: CorpusReader.quranFormat + 1)
        #expect(throws: QuranServer.Failure.self) { try other.verify(.bundledQuran) }
    }

    @Test(.needsQuran, arguments: WirdLanguage.allCases)
    func theSizeSaidBeforeTheFirstDownloadIsTheFilesOwn(language: WirdLanguage) throws {
        let name = CorpusReader.quranFileName(language)
        let file = try #require(Bundle.main.url(forResource: name, withExtension: "sqlite"))
        let bytes = try #require(file.resourceValues(forKeys: [.fileSizeKey]).fileSize)
        #expect(QuranDownload.size(in: language) == Int64((Double(bytes) / 1_000_000).rounded(.up)) * 1_000_000)
    }

    @Test func aFullPhoneIsToldFromAnotherFailure() {
        let full = CocoaError(.fileWriteOutOfSpace)
        #expect(QuranDownload.isFull(full))
        #expect(QuranDownload.isFull(POSIXError(.ENOSPC)))
        #expect(QuranDownload.isFull(URLError(.cannotWriteToFile, userInfo: [NSUnderlyingErrorKey: full])))
        #expect(!QuranDownload.isFull(URLError(.notConnectedToInternet)))
    }
}

/// The whole way from the question to the file kept, over a Worker that answers as a test says. The session finds that
/// Worker through a class, so the tests take it one at a time.
@Suite(.serialized) @MainActor
final class QuranDownloadTests {
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let settings: UserDefaults
    private let download: QuranDownload
    private let phone = Phone()

    init() throws {
        // Two over one name: the download keeps its own, away from the main actor.
        let name = UUID().uuidString
        settings = try Self.settings(name)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [Worker.self]
        Worker.begin()
        download = try QuranDownload(
            folder: folder, server: QuranServer(attest: phone, session: URLSession(configuration: configuration)),
            settings: Self.settings(name), now: { [noon = Date.noonInMakkah] in noon }
        )
    }

    private nonisolated static func settings(_ name: String) throws -> sending UserDefaults {
        try #require(UserDefaults(suiteName: name))
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    private func refresh(isFirst: Bool = false, evenIfRecent: Bool = true) async -> QuranDownload.Outcome {
        await download.refresh(.arabic, isFirst: isFirst, evenIfRecent: evenIfRecent) { _ in }
    }

    @Test(.needsQuran) func aFirstQuranIsKeptThenOnlyANewerOneIsBrought() async throws {
        let bytes = try Data(contentsOf: .bundledQuran)
        let manifest = try QuranManifest.naming(bytes)
        Worker.answers { path, request in
            switch path {
            case "/v1/quran/ar":
                request.value(forHTTPHeaderField: "If-None-Match") == "\"\(manifest.sha256)\""
                    ? (304, Data())
                    : try (200, manifest.sent)
            case "/quran": (200, bytes)
            default: nil
            }
        }

        #expect(await refresh(isFirst: true) == .kept)
        #expect(try Data(contentsOf: download.file(.arabic)) == bytes)
        #expect(Worker.asked == [
            "/v1/attest/challenge", "/v1/attest", "/v1/attest/challenge", "/v1/quran/ar", "/quran",
        ])
        Worker.begin(keepingItsAnswers: true)
        #expect(await refresh() == .unchanged)
        #expect(Worker.asked == ["/v1/attest/challenge", "/v1/quran/ar"], "the phone's key is registered once")
        Worker.begin(keepingItsAnswers: true)
        #expect(await refresh(isFirst: true) == .kept, "what did not open counts for nothing")
    }

    @Test(.needsQuran) func theOtherLanguagesFileServesUntilItsOwnIsKept() async throws {
        let bytes = try Data(contentsOf: .bundledQuran)
        let manifest = try QuranManifest.naming(bytes)
        Worker.answers { path, _ in
            switch path {
            case "/v1/quran/ar": try (200, manifest.sent)
            case "/quran": (200, bytes)
            default: nil
            }
        }
        try put("the English one", at: .english)
        #expect(download.files(.arabic) == [download.file(.arabic), download.file(.english)])

        #expect(await refresh(evenIfRecent: false) == .kept)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["quran-ar.sqlite"])
    }

    @Test func aPhoneRestoredWithoutItsFileAsksForItAtOnce() async {
        Worker.answers { path, request in
            path == "/v1/quran/ar"
                ? (request.value(forHTTPHeaderField: "If-None-Match") == nil ? 503 : 304, Data())
                : nil
        }
        settings.set("what the old phone had", forKey: SettingKey.quranChecksum(.arabic))
        settings.set(Date.noonInMakkah, forKey: SettingKey.quranCheckedAt(.arabic))

        #expect(await refresh(evenIfRecent: false) == .failed)
        #expect(Worker.asked.last == "/v1/quran/ar", "it was not asked for, or only for another than it had")
    }

    private func put(_ bytes: String, at language: WirdLanguage) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(bytes.utf8).write(to: download.file(language))
    }

    @Test(arguments: [(2, 0), (4, 2)]) func aRecentAnswerIsNotAskedForAgain(days: Double, requests: Int) async throws {
        Worker.answers { path, _ in path == "/v1/quran/ar" ? (304, Data()) : nil }
        try put("the one there", at: .arabic)
        settings.set("a key", forKey: SettingKey.quranAttestKey)
        settings.set(Date.noonInMakkah - days * 86400, forKey: SettingKey.quranCheckedAt(.arabic))

        #expect(await refresh(evenIfRecent: false) == .unchanged)
        #expect(Worker.asked.count == requests)
    }

    @Test func theLastCheckIsTheLastOneThatWasAnswered() async {
        let corpus = Corpus(language: .arabic, download: download) { _ in throw CocoaError(.fileNoSuchFile) }
        Worker.answers { path, _ in path == "/v1/quran/ar" ? (503, Data()) : nil }
        await corpus.fetchQuran(evenIfRecent: true)
        #expect(corpus.checkedAt == nil)

        Worker.answers { path, _ in path == "/v1/quran/ar" ? (304, Data()) : nil }
        await corpus.fetchQuran(evenIfRecent: true)
        #expect(corpus.checkedAt == .noonInMakkah)
    }

    @Test func aKeyTheWorkerDoesNotKnowAnyMoreGivesWayToANewOne() async {
        settings.set("an old key", forKey: SettingKey.quranAttestKey)
        Worker.answers { path, request in
            guard path == "/v1/quran/ar" else { return nil }
            return request.value(forHTTPHeaderField: "X-Attest-Key-Id") == "an old key"
                ? (401, Data(#"{"error":"unknown_key"}"#.utf8))
                : (304, Data())
        }

        #expect(await refresh() == .unchanged)
        #expect(settings.string(forKey: SettingKey.quranAttestKey) == "key 1")
    }

    @Test(arguments: [(DCError.Code.serverUnavailable, 1), (.invalidInput, 2)])
    func aKeyWaitsForApplesServerAndGivesWayAfterAnotherFailure(_ fault: DCError.Code, made: Int) async {
        Worker.answers { path, _ in path == "/v1/quran/ar" ? (304, Data()) : nil }
        phone.fault.withLock { $0 = fault }
        #expect(await refresh() == .failed)
        #expect(settings.string(forKey: SettingKey.quranAttestKey) == nil)

        phone.fault.withLock { $0 = nil }
        #expect(await refresh() == .unchanged)
        #expect(settings.string(forKey: SettingKey.quranAttestKey) == "key \(made)")
        #expect(settings.string(forKey: SettingKey.quranWaitingKey) == nil)
    }

    @Test func noKeyIsMadeWhileTheWorkerIsOutOfReach() async {
        Worker.answers { _, _ in throw URLError(.notConnectedToInternet) }
        #expect(await refresh() == .offline)
        #expect(phone.made.withLock(\.self) == 0)
    }

    @Test func aFileThatIsNotTheOneNamedIsAskedForOnceMoreAndNotKept() async throws {
        let manifest = try QuranManifest.naming(Data("the one named".utf8))
        Worker.answers { path, _ in
            switch path {
            case "/v1/quran/ar": try (200, manifest.sent)
            case "/quran": (200, Data("another".utf8))
            default: nil
            }
        }

        #expect(await refresh() == .failed)
        #expect(Worker.asked.count { $0 == "/quran" } == 2)
        #expect(!FileManager.default.fileExists(atPath: download.file(.arabic).path))
        #expect(
            settings.object(forKey: SettingKey.quranCheckedAt(.arabic)) == nil,
            "it is asked for at the next launch"
        )
    }

    @Test func aQuranWithOtherGlyphsIsNotEvenBrought() async throws {
        var manifest = try QuranManifest.naming(Data())
        manifest.glyphSha256 = "other"
        Worker.answers { [manifest] path, _ in path == "/v1/quran/ar" ? try (200, manifest.sent) : nil }

        #expect(await refresh() == .failed)
        #expect(!Worker.asked.contains("/quran"))
    }

    @Test func noInternetIsToldFromAWorkerThatIsDown() async {
        Worker.answers { _, _ in throw URLError(.notConnectedToInternet) }
        #expect(await refresh() == .offline)
        Worker.begin()
        Worker.answers { path, _ in path == "/v1/quran/ar" ? (503, Data()) : nil }
        #expect(await refresh() == .failed)
        #expect(Worker.asked.count { $0 == "/v1/quran/ar" } == 1, "a Worker that is down is not asked twice at once")
    }
}

/// A phone Apple vouches for, unless `fault` is what it answers.
private nonisolated struct Phone: AppAttesting {
    let isSupported = true
    let made = OSAllocatedUnfairLock(initialState: 0)
    let fault = OSAllocatedUnfairLock<DCError.Code?>(initialState: nil)

    func generateKey() async throws -> String {
        made.withLock {
            $0 += 1
            return "key \($0)"
        }
    }

    func attestKey(_: String, clientDataHash _: Data) async throws -> Data {
        if let fault = fault.withLock(\.self) {
            throw DCError(fault)
        }
        return Data()
    }

    func generateAssertion(_: String, clientDataHash _: Data) async throws -> Data {
        Data()
    }
}

/// Answers the download's requests as the test at hand says, and the keys' by itself.
private final nonisolated class Worker: URLProtocol, @unchecked Sendable {
    typealias Answers = @Sendable (_ path: String, URLRequest) throws -> (Int, Data)?

    private static let state = OSAllocatedUnfairLock<(answers: Answers, asked: [String])>(
        initialState: ({ _, _ in nil }, [])
    )

    static var asked: [String] { state.withLock(\.asked) }

    static func begin(keepingItsAnswers isKeeping: Bool = false) {
        state.withLock {
            $0.asked = []
            if !isKeeping {
                $0.answers = { _, _ in nil }
            }
        }
    }

    static func answers(_ answers: @escaping Answers) {
        state.withLock { $0.answers = answers }
    }

    override static func canInit(with _: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else { return }
        let answers = Self.state.withLock {
            $0.asked.append(url.path())
            return $0.answers
        }
        do {
            let (status, body) = try answers(url.path(), request) ?? Self.ofTheKeys(url.path())
            guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            else {
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}

    private static func ofTheKeys(_ path: String) -> (Int, Data) {
        path == "/v1/attest" ? (204, Data()) : (200, Data(#"{"challenge":"AAAA"}"#.utf8))
    }
}

private nonisolated extension QuranManifest {
    static func naming(_ file: Data, format: Int = CorpusReader.quranFormat) throws -> QuranManifest {
        try QuranManifest(
            formatVersion: format, sha256: SHA256.hash(data: file).hexadecimal,
            glyphSha256: QuranDownload.glyphSHA256, layoutSha256: QuranDownload.layoutSHA256,
            released: "2026-12-11", url: #require(URL(string: "https://files.example/quran"))
        )
    }

    /// As the Worker sends it.
    var sent: Data {
        get throws {
            let encoder = JSONEncoder()
            encoder.keyEncodingStrategy = .convertToSnakeCase
            return try encoder.encode(self)
        }
    }
}

private nonisolated extension URL {
    static var bundledQuran: URL {
        get throws { try #require(Bundle.main.url(forResource: "quran-ar", withExtension: "sqlite")) }
    }
}
