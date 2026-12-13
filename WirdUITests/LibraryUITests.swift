import XCTest

final class LibraryUITests: XCTestCase {
    @MainActor
    func testACollectionIsSearchedMadeAndDeleted() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons["Library"].tap()

        let shipped = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", al-Qaḥṭānī")).firstMatch
        XCTAssertTrue(shipped.waitForExistence(timeout: 10))
        shipped.tap()
        let search = app.searchFields["Search this Collection"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        let waking = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Waking,")).firstMatch
        XCTAssertTrue(waking.exists)
        search.tap()
        search.typeText("Morning")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Morning,")).firstMatch
            .waitForExistence(timeout: 5))
        XCTAssertFalse(waking.exists)
        app.buttons["Close"].firstMatch.tap()
        app.navigationBars.buttons["Library"].tap()

        app.buttons["My Collections, Programs you put together"].tap()
        app.buttons["New Collection"].firstMatch.tap()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.typeText("Friday")
        app.buttons["Done"].tap()
        let friday = app.buttons["Friday, No Programs"]
        XCTAssertTrue(friday.waitForExistence(timeout: 5))

        friday.tap()
        XCTAssertTrue(app.staticTexts["Your Programs appear here."].waitForExistence(timeout: 5))
        app.buttons["More"].tap()
        app.buttons["Delete Collection"].tap()
        app.buttons["Delete Collection"].firstMatch.tap()
        XCTAssertTrue(app.buttons["New Collection"].waitForExistence(timeout: 5))
        XCTAssertFalse(friday.exists)
    }

    @MainActor
    func testAProgramDeletedInItsCollectionCanBeHadBackUntilThePageIsLeft() throws {
        try needsQuran()
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-readInShares", "1", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons["Library"].tap()
        app.buttons["My Collections, Programs you put together"].tap()
        let friday = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Friday'")).firstMatch
        XCTAssertTrue(friday.waitForExistence(timeout: 5))
        friday.tap()

        let program = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'The Whole'")).firstMatch
        delete(program, in: app)
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        XCTAssertFalse(program.exists, "deleted, it is still on Today")
        app.tabBars.buttons["Library"].tap()
        let undo = app.buttons["Undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "another tab took Undo away")
        undo.tap()
        XCTAssertTrue(program.waitForExistence(timeout: 5))
        XCTAssertFalse(undo.exists)

        delete(program, in: app)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(friday.waitForExistence(timeout: 5))
        friday.tap()
        XCTAssertTrue(app.staticTexts["Your Programs appear here."].waitForExistence(timeout: 5))
        XCTAssertFalse(undo.exists, "the page was left")
    }

    @MainActor
    private func delete(_ program: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(program.waitForExistence(timeout: 5))
        program.press(forDuration: 1)
        let delete = app.buttons["Delete Program"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5))
        XCTAssertFalse(program.exists)
    }
}
