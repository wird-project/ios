import XCTest

final class BookmarksUITests: XCTestCase {
    override func setUpWithError() throws {
        try needsQuran()
    }

    @MainActor
    func testABookmarkIsRemovedPutBackAndMoved() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-bookmarks", "2255,18010,36001", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons["Qur’an"].tap()
        app.buttons["All 3, Bookmarks"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Bookmarks"].waitForExistence(timeout: 5))
        app.buttons["Edit"].tap()
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove '"))
        let names = { rows.allElementsBoundByIndex.map(\.label) }
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(names(), ["Remove Ya-Sin", "Remove Al-Kahf", "Remove Al-Baqarah"], "the newest first")

        app.buttons["Remove Al-Kahf"].tap()
        XCTAssertTrue(app.buttons["Remove Al-Kahf"].waitForNonExistence(timeout: 5))
        app.buttons["Undo"].tap()
        XCTAssertTrue(app.buttons["Remove Al-Kahf"].waitForExistence(timeout: 5))
        XCTAssertEqual(names(), ["Remove Ya-Sin", "Remove Al-Kahf", "Remove Al-Baqarah"])

        let handle = { (name: String) in
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Reorder \(name)")).firstMatch
        }
        handle("Ya-Sin").press(forDuration: 0.5, thenDragTo: handle("Al-Baqarah"))
        XCTAssertEqual(names(), ["Remove Al-Kahf", "Remove Al-Baqarah", "Remove Ya-Sin"])
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 5))
    }
}
