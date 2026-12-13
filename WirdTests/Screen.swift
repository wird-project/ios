import SwiftUI
import Testing
import UIKit
@testable import Wird

/// The tests that show a window. There is one screen, so they take it one at a time.
@Suite(.serialized)
@MainActor
enum OnScreen {}

/// A view shown in a window of its own, read from the tree VoiceOver reads.
@MainActor
struct Screen {
    private let window: UIWindow

    /// Shows `view` in English for as long as `read` goes on.
    static func show(
        _ view: some View, in app: AppModels, _ read: @MainActor (Screen) async throws -> Void
    ) async throws {
        try turnOnAccessibility()
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: view.models(app).environment(\.locale, Locale(identifier: "en"))
        )
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await read(Screen(window: window))
    }

    /// The stops, in the order VoiceOver goes through them.
    var stops: [NSObject] { Self.stops(in: window) }

    /// What is said at each stop, with [h] for a heading, [b] for a button and [s] for what is chosen. A text of
    /// the corpus, Arabic or long, is told by a dash, so that none is typed in a test.
    var said: [String] {
        stops.map { stop in
            let label = stop.accessibilityLabel ?? "none"
            let traits: [(UIAccessibilityTraits, String)] = [(.header, "h"), (.button, "b"), (.selected, "s")]
            return (label.contains(/\p{Arabic}/) || label.count > 200 ? "-" : label)
                + traits.filter { stop.accessibilityTraits.contains($0.0) }.map { " [\($0.1)]" }.joined()
        }
    }

    /// Waits until this is what VoiceOver says first.
    func says(_ first: [String], sourceLocation: SourceLocation = #_sourceLocation) async throws {
        try await comes { Array(said.prefix(first.count)) == first }
        #expect(Array(said.prefix(first.count)) == first, sourceLocation: sourceLocation)
    }

    /// Waits for a stop, and ends the test where none comes.
    @discardableResult
    func stop(
        sourceLocation: SourceLocation = #_sourceLocation, where isIt: @MainActor (NSObject) -> Bool
    ) async throws -> NSObject {
        try await comes { stops.contains(where: isIt) }
        let found = stops.first(where: isIt)
        return try #require(found, "VoiceOver stops at \(said)", sourceLocation: sourceLocation)
    }

    @discardableResult
    func stop(_ label: String, sourceLocation: SourceLocation = #_sourceLocation) async throws -> NSObject {
        try await stop(sourceLocation: sourceLocation) { $0.accessibilityLabel == label }
    }

    /// Brings the foot of the page up: a list makes its last rows only there.
    func scrollToEnd() {
        func lists(in view: UIView) -> [UIScrollView] {
            (view as? UIScrollView).map { [$0] } ?? view.subviews.flatMap(lists)
        }
        for list in lists(in: window) {
            let foot = list.contentSize.height + list.adjustedContentInset.bottom - list.bounds.height
            list.contentOffset.y = max(foot, list.contentOffset.y)
        }
    }

    /// Goes back as a two-finger scrub does, where a view answers it.
    func scrub() -> Bool {
        func answers(_ view: UIView) -> Bool {
            view.accessibilityPerformEscape() || view.subviews.contains(where: answers)
        }
        return answers(window)
    }

    private static func stops(in object: NSObject) -> [NSObject] {
        if object.accessibilityElementsHidden || (object as? UIView)?.isHidden == true {
            return []
        }
        if object.isAccessibilityElement {
            return [object]
        }
        if let elements = object.accessibilityElements as? [NSObject] {
            return elements.flatMap(stops)
        }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 {
            return (0 ..< count).compactMap { object.accessibilityElement(at: $0) as? NSObject }.flatMap(stops)
        }
        return (object as? UIView)?.subviews.flatMap(stops) ?? []
    }

    /// SwiftUI builds the tree only while something reads it. Nothing public turns that on, so a new iOS can take this
    /// away. The tests run in an app of their own, which ends with them, so nothing turns it off.
    private static func turnOnAccessibility() throws {
        let library = (ProcessInfo.processInfo.environment["SIMULATOR_ROOT"] ?? "") + "/usr/lib/libAccessibility.dylib"
        let symbol = try #require(
            dlopen(library, RTLD_NOW).flatMap { dlsym($0, "_AXSSetAutomationEnabled") },
            "This iOS has no _AXSSetAutomationEnabled: find what makes SwiftUI build its accessibility tree now"
        )
        unsafeBitCast(symbol, to: (@convention(c) (Int32) -> Void).self)(1)
    }
}
