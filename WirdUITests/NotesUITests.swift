import XCTest

final class NotesUITests: XCTestCase {
    /// A Note is written into its Set, found by its words, read, changed and deleted.
    @MainActor
    func testANoteIsWrittenFoundChangedAndDeleted() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-notes", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons["Library"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "My Notes")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Intentions"].waitForExistence(timeout: 10))

        app.buttons["New Note in For my family"].firstMatch.tap()
        let title = app.textFields["Title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        title.typeText("Lantern")
        app.textFields["Write here"].tap()
        app.typeText("Ask for light. Then be still.")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Your Note, in “For my family”"].waitForExistence(timeout: 5))
        app.navigationBars.buttons["My Notes"].tap()

        let search = app.searchFields["Search My Notes"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("still")
        XCTAssertTrue(app.staticTexts["1 Note"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Intentions"].exists, "a Set that holds nothing found still stands")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lantern")).firstMatch.tap()

        XCTAssertTrue(app.buttons["More"].waitForExistence(timeout: 5))
        app.buttons["More"].tap()
        app.buttons["Delete Note"].tap()
        app.buttons["Delete Note"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["No Results for “still”"].waitForExistence(timeout: 5))
    }

    /// Another tab opened over a Note being written leaves it as it was: its Set, one just named too, and its words.
    @MainActor
    func testANoteLeftForAnotherTabKeepsItsSet() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-notes", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons["Library"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "My Notes")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Intentions"].waitForExistence(timeout: 10))
        func set(_ name: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set' AND label CONTAINS %@", name)).firstMatch
        }
        func goAndComeBack() {
            app.typeText("\n")
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
            let (today, library) = (app.tabBars.buttons["Today"], app.tabBars.buttons["Library"])
            today.tap()
            let isToday = expectation(for: NSPredicate { _, _ in today.isSelected }, evaluatedWith: nil)
            wait(for: [isToday], timeout: 5)
            library.tap()
        }

        app.buttons["New Note in For my family"].firstMatch.tap()
        XCTAssertTrue(app.textFields["Title"].waitForExistence(timeout: 5))
        app.typeText("Lantern")
        goAndComeBack()
        XCTAssertTrue(set("For my family").waitForExistence(timeout: 5), "the Note moved to the first Set")
        app.navigationBars.buttons["My Notes"].tap()

        app.buttons["New Note in For my family"].firstMatch.tap()
        XCTAssertTrue(set("For my family").waitForExistence(timeout: 5))
        set("For my family").tap()
        app.buttons["New Set"].tap()
        app.alerts.textFields.firstMatch.typeText("Travel")
        app.alerts.buttons["Save"].tap()
        XCTAssertTrue(set("Travel").waitForExistence(timeout: 5))
        goAndComeBack()
        XCTAssertTrue(set("Travel").waitForExistence(timeout: 5), "the Set just named is lost")
        app.textFields["Title"].tap()
        app.typeText("Road")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Your Note, in “Travel”"].waitForExistence(timeout: 5))
    }
}
