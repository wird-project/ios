import CryptoKit
import DeviceCheck
import Foundation
import WirdData
import WirdDomain

/// Apple's proof that it is this app, on a real phone, that asks.
nonisolated protocol AppAttesting: Sendable {
    var isSupported: Bool { get }
    func generateKey() async throws -> String
    func attestKey(_ keyId: String, clientDataHash: Data) async throws -> Data
    func generateAssertion(_ keyId: String, clientDataHash: Data) async throws -> Data
}

extension DCAppAttestService: AppAttesting {}

/// The site's Worker, and the three things asked of it: to know the phone's key, what Qurʾān it has, and its file.
nonisolated struct QuranServer {
    enum Failure: Error, CustomStringConvertible {
        /// A request answered with another status than it should, and what the Worker says of it.
        case status(String, Int, String?)
        /// What came is not what was named.
        case refused(String)

        var description: String {
            switch self {
            case let .status(request, status, reason): "\(request) answered \(status) \(reason ?? "")"
            case let .refused(reason): "refused: \(reason)"
            }
        }
    }

    private struct Answer {
        let body: Data
        let status: Int
        /// What the Worker says went wrong.
        var reason: String? { (try? JSONDecoder().decode([String: String].self, from: body))?["error"] }
    }

    private static let address = "https://api.wird-project.com"

    private let attest: any AppAttesting
    private let session: URLSession

    init(attest: any AppAttesting = DCAppAttestService.shared, session: URLSession = .init(configuration: .ephemeral)) {
        self.attest = attest
        self.session = session
    }

    /// Whether this device can prove what it is. A simulator cannot.
    var isSupported: Bool { attest.isSupported }

    func makeKey() async throws -> String {
        try await attest.generateKey()
    }

    /// Has Apple attest the key, and the Worker know it.
    func register(_ key: String, over challenge: String) async throws {
        guard let bytes = Data(base64Encoded: challenge) else { throw Failure.refused("challenge is not base64") }
        let proof = try await attest.attestKey(key, clientDataHash: Data(SHA256.hash(data: bytes)))
        var request = try request("/v1/attest", "POST")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode([
            "keyId": key, "attestation": proof.base64EncodedString(), "challenge": challenge,
        ])
        try await send(request, expecting: 204)
    }

    /// What the Worker has in this language, or `nil` where it is the file with this sum.
    func manifest(of language: WirdLanguage, unless sum: String?, key: String) async throws -> QuranManifest? {
        let path = "/v1/quran/\(language.rawValue)?format=\(CorpusReader.quranFormat)"
        let challenge = try await challenge()
        let proof = try await attest.generateAssertion(
            key, clientDataHash: Data(SHA256.hash(data: Data("GET \(path)\n\(challenge)".utf8)))
        )
        var request = try request(path)
        request.setValue(key, forHTTPHeaderField: "X-Attest-Key-Id")
        request.setValue(challenge, forHTTPHeaderField: "X-Attest-Challenge")
        request.setValue(proof.base64EncodedString(), forHTTPHeaderField: "X-Attest-Assertion")
        if let sum {
            request.setValue("\"\(sum)\"", forHTTPHeaderField: "If-None-Match")
        }
        let answer = try await send(request, expecting: 200, 304)
        guard answer.status == 200 else { return nil }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(QuranManifest.self, from: answer.body)
    }

    /// Brings a file to a place that the caller empties.
    func file(at url: URL, progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let (file, response) = try await session.download(from: url, delegate: Watch(report: progress))
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            try? FileManager.default.removeItem(at: file)
            throw Failure.refused("the file answered \(status)")
        }
        return file
    }

    /// What the next proof is made over, so that none can be sent twice.
    func challenge() async throws -> String {
        let answer = try await send(request("/v1/attest/challenge", "POST"), expecting: 200)
        guard let challenge = try JSONDecoder().decode([String: String].self, from: answer.body)["challenge"] else {
            throw Failure.refused("no challenge")
        }
        return challenge
    }

    private func request(_ path: String, _ method: String = "GET") throws -> URLRequest {
        guard let url = URL(string: Self.address + path) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.httpMethod = method
        return request
    }

    @discardableResult
    private func send(_ request: URLRequest, expecting expected: Int...) async throws -> Answer {
        let (body, response) = try await session.data(for: request)
        let answer = Answer(body: body, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
        guard expected.contains(answer.status) else {
            throw Failure.status(request.url?.path() ?? "", answer.status, answer.reason)
        }
        return answer
    }
}

/// Passes on how far a download has come. It is unchecked because the session writes `watching` once, as it makes the
/// task, and nothing reads it.
private final class Watch: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let report: @Sendable (Double) -> Void
    private var watching: NSKeyValueObservation?

    init(report: @escaping @Sendable (Double) -> Void) {
        self.report = report
    }

    func urlSession(_: URLSession, didCreateTask task: URLSessionTask) {
        watching = task.progress.observe(\.fractionCompleted) { [report] progress, _ in
            report(progress.fractionCompleted)
        }
    }
}
