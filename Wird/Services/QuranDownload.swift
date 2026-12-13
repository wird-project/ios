import CryptoKit
import DeviceCheck
import Foundation
import os
import WirdData
import WirdDomain
import WirdUI

/// Brings the Qurʾān's file from the site's Worker, where App Attest proves that it is the app that asks. A file is
/// kept only once it has passed every check, and the reader opens it from then on.
actor QuranDownload {
    nonisolated enum Outcome { case kept, unchanged, failed, offline, full }

    /// What the bundled fonts of the pages were checked against: a Qurʾān with other glyphs or another layout would
    /// be drawn wrong, and is refused.
    nonisolated static let glyphSHA256 = "71e111faca189ad3b8098171d8829d0384eb79fc152fe15e0b05bed4572b5517"
    nonisolated static let layoutSHA256 = "0bee5d0e605fb2ac096e8ab066ae3e4df0f265e34f67473f3de50c0898e709be"

    /// How many bytes a first download brings, rounded up to a whole megabyte: what the first open says before it.
    nonisolated static func size(in language: WirdLanguage) -> Int64 {
        language == .arabic ? 11_000_000 : 12_000_000
    }

    private let folder: URL
    private let server: QuranServer
    private let settings: UserDefaults
    private let now: @Sendable () -> Date
    /// What the last run did, for the debug sheet.
    private var steps: [String] = []

    /// A new Qurʾān is made every 3 days, and Quran Foundation wants a copy refreshed within 7.
    private static let interval: TimeInterval = 3 * 86400

    init(
        folder: URL = .applicationSupportDirectory.appending(path: "Quran"), server: QuranServer = QuranServer(),
        settings: UserDefaults = .standard, now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.folder = folder
        self.server = server
        self.settings = settings
        self.now = now
    }

    /// Where the Qurʾān in this language is kept.
    nonisolated func file(_ language: WirdLanguage) -> URL {
        folder.appending(path: "quran-\(language.rawValue).sqlite")
    }

    /// When the last check in this language was answered.
    func checkedAt(_ language: WirdLanguage) -> Date? {
        settings.object(forKey: SettingKey.quranCheckedAt(language)) as? Date
    }

    /// The files to read the Qurʾān from in this language, the best first: the other language's serves until its own
    /// is there, for the Arabic is in each.
    nonisolated func files(_ language: WirdLanguage) -> [URL] {
        [file(language)] + others(than: language)
    }

    private nonisolated func others(than language: WirdLanguage) -> [URL] {
        WirdLanguage.allCases.filter { $0 != language }.map(file)
    }

    /// Asks for a newer file where the last answer is old. `isFirst` says that the app has no Qurʾān that opens. What
    /// is known of a file that does not open, or did not come along to a new phone, counts for nothing: a whole one is
    /// brought.
    func refresh(
        _ language: WirdLanguage, isFirst: Bool, evenIfRecent: Bool,
        progress: @escaping @Sendable (Double) -> Void
    ) async -> Outcome {
        guard server.isSupported else { return .failed }
        if isFirst || !FileManager.default.fileExists(atPath: file(language).path) {
            settings.removeObject(forKey: SettingKey.quranChecksum(language))
            settings.removeObject(forKey: SettingKey.quranCheckedAt(language))
        }
        guard evenIfRecent || checkedAt(language).map({ now().timeIntervalSince($0) > Self.interval }) ?? true else {
            return .unchanged
        }
        steps = [now().formatted(date: .numeric, time: .standard)]
        defer { settings.set(steps, forKey: SettingKey.quranDownloadSteps) }
        do {
            return try await check(language, mayRetry: true, progress) ? .kept : .unchanged
        } catch {
            note("failed: \((error as? URLError).map { "network error \($0.code.rawValue)" } ?? "\(error)")")
            Logger.app.warning("The Qurʾān did not come: \(error.kind, privacy: .public) \(error)")
            return Self.outcome(of: error)
        }
    }

    /// Whether a newer file came and was kept.
    private func check(
        _ language: WirdLanguage, mayRetry: Bool, _ progress: @escaping @Sendable (Double) -> Void
    ) async throws -> Bool {
        do {
            let sum = settings.string(forKey: SettingKey.quranChecksum(language))
            let manifest = try await server.manifest(of: language, unless: sum, key: key())
            if let manifest {
                note("released \(manifest.released), sha256 \(manifest.sha256.prefix(8))")
                try await keep(manifest, as: language, progress)
            }
            note(manifest == nil ? "unchanged" : "kept")
            settings.set(now(), forKey: SettingKey.quranCheckedAt(language))
            return manifest != nil
        } catch where mayRetry && isWorthAnotherTry(error) {
            note("\(error), once more")
            return try await check(language, mayRetry: false, progress)
        }
    }

    /// The phone's key, registered once for each time the app is installed. Apple wants few of them on a phone: one its
    /// server could not attest yet is tried again, and after any other failure another is made.
    private func key() async throws -> String {
        if let key = settings.string(forKey: SettingKey.quranAttestKey) {
            return key
        }
        let challenge = try await server.challenge()
        let waiting = settings.string(forKey: SettingKey.quranWaitingKey)
        let key = if let waiting {
            waiting
        } else {
            try await server.makeKey()
        }
        settings.set(key, forKey: SettingKey.quranWaitingKey)
        do {
            try await server.register(key, over: challenge)
        } catch let error as DCError where error.code == .serverUnavailable {
            throw error
        } catch {
            settings.removeObject(forKey: SettingKey.quranWaitingKey)
            throw error
        }
        note("registered")
        settings.removeObject(forKey: SettingKey.quranWaitingKey)
        settings.set(key, forKey: SettingKey.quranAttestKey)
        return key
    }

    /// A file that did not pass may come whole the next time, and a key that is not known any more gives way to a new
    /// one.
    private func isWorthAnotherTry(_ error: any Error) -> Bool {
        switch error {
        case QuranServer.Failure.refused:
            return true
        case let QuranServer.Failure.status(_, status, reason) where status == 401:
            if reason == "unknown_key" {
                settings.removeObject(forKey: SettingKey.quranAttestKey)
            }
            return true
        case let error as DCError where error.code == .invalidKey:
            settings.removeObject(forKey: SettingKey.quranAttestKey)
            return true
        default:
            return false
        }
    }

    private func keep(
        _ manifest: QuranManifest, as language: WirdLanguage, _ progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        guard manifest.glyphSha256 == Self.glyphSHA256, manifest.layoutSha256 == Self.layoutSHA256 else {
            throw QuranServer.Failure.refused("glyphs or layout differ")
        }
        let new = try await server.file(at: manifest.url, progress: progress)
        defer { try? FileManager.default.removeItem(at: new) }
        try manifest.verify(new)

        var kept = file(language)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: kept.path) {
            _ = try FileManager.default.replaceItemAt(kept, withItemAt: new)
        } else {
            try FileManager.default.moveItem(at: new, to: kept)
        }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try kept.setResourceValues(values)
        settings.set(manifest.sha256, forKey: SettingKey.quranChecksum(language))
        // Read no more: what has one open reads it to its end.
        for other in others(than: language) {
            try? FileManager.default.removeItem(at: other)
        }
    }

    private func note(_ step: String) {
        steps.append(step)
    }

    // MARK: - What went wrong

    private static let offline: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
    ]

    private static func outcome(of error: any Error) -> Outcome {
        if isFull(error) {
            return .full
        }
        return (error as? URLError).map { offline.contains($0.code) } ?? false ? .offline : .failed
    }

    nonisolated static func isFull(_ error: any Error) -> Bool {
        let error = error as NSError
        return (error.domain == NSCocoaErrorDomain && error.code == CocoaError.fileWriteOutOfSpace.rawValue)
            || (error.domain == NSPOSIXErrorDomain && error.code == Int(ENOSPC))
            || error.underlyingErrors.contains(where: isFull)
    }
}

/// What the Worker says of the file it has.
nonisolated struct QuranManifest: Codable {
    var formatVersion: Int
    var sha256: String
    var glyphSha256: String
    var layoutSha256: String
    var released: String
    var url: URL

    /// Throws where a file is not the one named here, byte for byte, or not in the format this build reads.
    func verify(_ file: URL, format: Int = CorpusReader.quranFormat) throws {
        let sum = SHA256.hash(data: try Data(contentsOf: file, options: .mappedIfSafe)).hexadecimal
        guard sum == sha256 else { throw QuranServer.Failure.refused("sha256 \(sum.prefix(8)) differs") }
        guard formatVersion == format, try CorpusReader.quranFormat(at: file.path) == format else {
            throw QuranServer.Failure.refused("format differs")
        }
    }
}

extension SHA256.Digest {
    nonisolated var hexadecimal: String { map { String(format: "%02x", $0) }.joined() }
}
