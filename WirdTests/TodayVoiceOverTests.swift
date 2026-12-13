import SwiftUI
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore

extension OnScreen {
    /// What VoiceOver stops at on Today.
    @MainActor
    struct TodayVoiceOverTests {
        @Test func eachPartBeginsWithAHeadingAlsoWhereNoneIsShown() async throws {
            let app = AppModels.bundledPreview(language: .english) { .noonInMakkah }
            let friday = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
            let allDay = try #require(app.stores.library.addProgram(
                to: friday, name: "All day", schedule: Schedule(resets: .daily, daily: .allDay)
            ))
            app.stores.library.addPractice(to: allDay, selection: .dhikr(dhikrID: 128), goal: nil)
            [.shipped(1001), .shipped(2701), .shipped(2702), allDay].forEach { app.stores.myWird.add($0) }

            try await Screen.show(TodayAtNoon(), in: app) { screen in
                try await screen.stop("At hand")
                let said = screen.said
                #expect(said.filter { $0.contains("[h]") } == [
                    "Today’s Wird [h]", "At hand [h]", "Now [h]", "Open all day [h]", "Asr [h]",
                    "Thursday 7 Rabiʻ I [h]",
                    "Fajr [h]",
                ])
                let chip = try #require(said.firstIndex { $0.hasPrefix("Remembrance when leaving the home") })
                #expect(chip > 0 && said[chip - 1] == "At hand [h]")
            }
        }

        @Test func aProgramWithNoPracticesOpensItsPage() async throws {
            let app = AppModels.bundledPreview(language: .english) { .noonInMakkah }
            let own = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
            let empty = try #require(app.stores.library.addProgram(to: own, name: "Emptied", schedule: nil))
            app.stores.myWird.add(empty)

            try await Screen.show(MyWirdView(), in: app) { screen in
                let card = try await screen.stop { $0.accessibilityLabel?.hasPrefix("Emptied") == true }
                _ = card.accessibilityActivate()
                try await screen.stop { $0.accessibilityLabel?.hasPrefix("In My Wird") == true }
            }
        }
    }

    /// Everything over the tabs closes for a touched reminder, but for changes that are not kept yet.
    @MainActor
    struct CloseAllTests {
        @Test func sheetsCloseOneOverTheOtherAndStayWhereSomethingIsNotKept() async throws {
            let sheets = OpenSheets()
            sheets.hasChanges = true
            try await Screen.show(SheetOverSheet(sheets: sheets), in: .bundledPreview(language: .english)) { screen in
                try await screen.stop("Second")
                let scenes = UIApplication.shared.connectedScenes
                let shown = scenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
                let window = try #require(shown)
                let isRefused = await !window.closeAll(withPages: false)
                #expect(isRefused && sheets.isFirst && sheets.isSecond)
                try await screen.stop("Discard Changes")

                sheets.hasChanges = false
                try await comes { !screen.said.contains("Discard Changes [b]") }
                let isClosed = await window.closeAll(withPages: true)
                #expect(isClosed && !sheets.isFirst && window.rootViewController?.presentedViewController == nil)
            }
        }
    }
}

/// Today at one fixed time. `MyWirdView` goes by the phone's clock, and its headings change with the hour and the day.
private struct TodayAtNoon: View {
    @Environment(Openings.self) private var openings
    @Namespace private var cards

    var body: some View {
        TodayPage(today: openings.today(at: .noonInMakkah), cards: cards, add: {}, act: { _, _ in })
    }
}

@Observable private final class OpenSheets {
    var isFirst = true
    var isSecond = true
    var hasChanges = false
}

private struct SheetOverSheet: View {
    @Bindable var sheets: OpenSheets

    var body: some View {
        Text(verbatim: "Under").sheet(isPresented: $sheets.isFirst) {
            Text(verbatim: "First").sheet(isPresented: $sheets.isSecond) {
                Text(verbatim: "Second").asksBeforeLosing(sheets.hasChanges)
            }
        }
    }
}
