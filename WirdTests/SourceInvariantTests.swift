import Foundation
import Testing
import WirdDomain

struct SourceInvariantTests {
    static var repoRoot: URL {
        var url = URL(fileURLWithPath: #filePath)
        url.deleteLastPathComponent()
        url.deleteLastPathComponent()
        return url
    }

    static let searched = [
        "Wird",
        "WirdNotification",
        "WirdTests",
        "WirdUITests",
        "WirdKit/Sources",
        "WirdKit/Tests",
    ]

    static let allowedImports: Set = [
        "Adhan", "BackgroundTasks", "CoreData", "CoreGraphics", "CoreImage", "CoreLocation", "CoreText", "CryptoKit",
        "DeviceCheck", "Foundation", "GRDB", "ImageIO", "Network", "OSLog", "Observation", "PhotosUI", "SQLite3",
        "SwiftData", "SwiftUI", "Testing", "UIKit", "UserNotifications", "UserNotificationsUI", "Wird", "WirdData",
        "WirdDomain", "WirdStore", "WirdUI", "XCTest", "os",
    ]

    struct Source: Sendable {
        let path: String
        let text: String
    }

    static let sources: [Source] = searched.flatMap { target -> [Source] in
        let walk = FileManager.default.enumerator(atPath: repoRoot.appending(path: target).path)
        return (walk?.compactMap { $0 as? String } ?? [])
            .filter { $0.hasSuffix(".swift") && $0 != "SourceInvariantTests.swift" }
            .compactMap { file in
                let path = "\(target)/\(file)"
                let text = try? String(contentsOf: repoRoot.appending(path: path), encoding: .utf8)
                return text.map { Source(path: path, text: $0) }
            }
    }

    static func offenders(matching needle: String, allowing allowed: [String] = []) -> [String] {
        sources
            .filter { source in !allowed.contains { source.path.contains($0) } }
            .filter { $0.text.contains(needle) }
            .map(\.path)
    }

    static let notificationTextAssignments = 2

    static func lines(matching expression: Regex<AnyRegexOutput>, within scope: String) -> [String] {
        sources
            .filter { $0.text.contains(scope) }
            .flatMap { source in
                source.text
                    .split(separator: "\n", omittingEmptySubsequences: false)
                    .filter { $0.firstMatch(of: expression) != nil }
                    .map { "\(source.path): \($0.trimmingCharacters(in: .whitespaces))" }
            }
    }

    @Test func theWalkReachesEveryTargetTheseInvariantsBind() {
        #expect(
            Self.sources.count > 100,
            "the walk read \(Self.sources.count) Swift files — every invariant in this file would pass on an empty tree"
        )

        for target in Self.searched {
            #expect(
                Self.sources.contains { $0.path.hasPrefix(target + "/") },
                "\(target) was not walked, so every invariant in this file stops short of it"
            )
        }
    }

    @Test func theSourceTreeHoldsEveryInvariantTheRulesDeclare() {
        for needle in ["ObservableObject", "@Published", "@StateObject"] {
            #expect(
                Self.offenders(matching: needle).isEmpty,
                "\(needle) — the view layer is @Observable + @State + @Environment"
            )
        }

        #expect(
            Self.offenders(matching: "@Attribute(.unique)").isEmpty,
            "CloudKit rejects a unique attribute at runtime"
        )

        let practice = Practice(id: .shipped(1), selection: .dhikr(dhikrID: 1), goal: nil, proof: [])
        #expect(
            Mirror(reflecting: practice).children.compactMap(\.label) == ["id", "selection", "goal", "share", "proof"],
            "a sitting keeps its Practices as they stood, so a Practice carries no name or text: labels resolve live"
        )

        #expect(
            Self.offenders(
                matching: "import GRDB",
                allowing: ["WirdKit/Sources/WirdData/", "WirdKit/Tests/WirdDataTests/"]
            ).isEmpty,
            "GRDB is confined to WirdData and its own tests; no GRDB type escapes CorpusReader"
        )
    }

    @Test func onlyTheseFrameworksAreImported() throws {
        let statement = try Regex(
            #"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|package|internal|fileprivate|private)\s+)?"#
                + #"import\s+(?:(?:struct|class|enum|protocol|func|typealias|let|var)\s+)?(\w+)"#,
            as: (Substring, Substring).self
        )
        let imported = Self.sources.flatMap { source in
            source.text.split(separator: "\n").compactMap { line in
                line.firstMatch(of: statement).map { (path: source.path, module: String($0.output.1)) }
            }
        }
        #expect(imported.count > Self.sources.count, "the sweep read \(imported.count) imports, so it passes over some")

        let others = imported.filter { !Self.allowedImports.contains($0.module) }.map { "\($0.path): \($0.module)" }
        #expect(
            others.isEmpty,
            """
            a framework nobody allowed: \(others). One that generates, translates or speaks text stays out of this app \
            (compliance Rules 4 and 5); add any other to the list
            """
        )
    }

    /// The app never shares the reader's own Programs and Notes: what may be shared is `nil` for those.
    @Test func everyShareButtonAsksWhetherItsTextMayBeShared() throws {
        let button = try Regex(#"ShareLink\(|UIActivityViewController\.share\b"#)
        let buttons = Self.lines(matching: button, within: "Share")
        #expect(buttons.count >= 9, "the sweep found \(buttons.count) Share buttons, so it passes over some")

        let asking =
            try Regex(#"ShareLink\(item: shared\b|\.shared\(in: locale\)\.map\(UIActivityViewController\.share\)"#)
        let others = buttons.filter { $0.firstMatch(of: asking) == nil }
        #expect(others.isEmpty, "a text is shared without `shared(…)`, which keeps the reader's own back: \(others)")
    }

    @Test func nothingComposesANotificationsOwnWordsOutOfChromeAndCorpusText() throws {
        let assignment = try Regex(#"\.(?:title|subtitle|body)\s*=\s*\S"#)
        let written = Self.lines(matching: assignment, within: "UNMutableNotificationContent")
        #expect(
            written.count >= Self.notificationTextAssignments,
            """
            the sweep found \(written.count) of at least \(Self.notificationTextAssignments) notification \
            text assignments — it would pass over a body it never read
            """
        )

        let composed = written.filter { $0.contains("\"") || $0.contains(" + ") }
        #expect(
            composed.isEmpty,
            """
            a notification's own words are assembled rather than carried, so a Program's name or a \
            reader's own could be joined to corpus text (compliance Rule 1, Rule 3): \(composed)
            """
        )
    }

    @Test func nothingEverSetsABadge() {
        for needle in ["setBadgeCount", "applicationIconBadgeNumber", "content.badge", ".badge = "] {
            #expect(
                Self.offenders(matching: needle).isEmpty,
                "\(needle) — a badge counting unmet worship is Rule 1's and neverlist §7's, and nothing may set one"
            )
        }
    }
}
