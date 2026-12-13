import Foundation
import os
import WirdStore

extension Bundle {
    /// The app's identifier, which the build's settings give.
    nonisolated static let appIdentifier = main.bundleIdentifier ?? "Wird"
}

extension Logger {
    /// The app's log. A text of the reader's never goes in it, and a value that could hold one is private.
    nonisolated static let app = Logger(subsystem: Bundle.appIdentifier, category: "app")
}

extension OSSignposter {
    /// Seen in Instruments' os_signpost track, under the app's identifier and «Search».
    nonisolated static let search = OSSignposter(subsystem: Bundle.appIdentifier, category: "Search")
}

extension Error {
    /// «NSCocoaErrorDomain 640»: which error it is, which the log can say aloud. What it holds is private there.
    nonisolated var kind: String {
        let error = self as NSError
        return "\(error.domain) \(error.code)"
    }
}

/// What the stores write to the app's log.
struct StoreLog: StoreLogging {
    nonisolated func debug(_ message: String) {
        Logger.app.debug("\(message, privacy: .public)")
    }

    nonisolated func error(_ message: String, _ cause: (any Error)?) {
        let (kind, words) = (cause?.kind ?? "", cause.map { "\($0)" } ?? "")
        Logger.app.error("\(message, privacy: .public) \(kind, privacy: .public) \(words, privacy: .private)")
    }
}
