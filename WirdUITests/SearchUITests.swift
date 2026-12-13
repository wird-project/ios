import XCTest

final class SearchUITests: XCTestCase {
    /// The Qurʾān leads the texts, then the adhkār, then the reader's Notes; each opens where it is read.
    @MainActor
    func testEachKindIsFoundInItsOrderAndOpened() throws {
        try needsQuran()
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-notes", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons["Search"].tap()
        let field = app.searchFields["Programs and texts"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("morning\n")
        func button(_ words: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        }
        func assertInOrder(_ kinds: [String]) {
            let places = kinds.map { app.staticTexts[$0].frame.minY }
            XCTAssertEqual(places, places.sorted(), "\(kinds)")
        }
        let back = app.navigationBars.buttons["Back"], program = button("Morning, At Fajr")

        XCTAssertTrue(program.waitForExistence(timeout: 10))
        assertInOrder(["Programs", "Qur’an", "Adhkar", "Notes"])
        app.buttons["Texts"].tap()
        XCTAssertTrue(program.waitForNonExistence(timeout: 5))
        assertInOrder(["Qur’an", "Adhkar", "Notes"])

        button("Ali 'Imran 41, Page 55").tap()
        XCTAssertTrue(app.staticTexts["Ali 'Imran 41, Juzʾ 3, Page 55 of 604"].waitForExistence(timeout: 10))
        app.buttons["Close"].firstMatch.tap()

        button("entered a new morning").tap()
        XCTAssertTrue(app.buttons["More"].waitForExistence(timeout: 5))
        app.buttons["More"].tap()
        XCTAssertTrue(app.buttons["Share"].waitForExistence(timeout: 5))
        app.buttons["Copy"].tap()
        back.tap()

        button("Your Note, in “Intentions”").tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 5))
        app.buttons["More"].tap()
        XCTAssertFalse(app.buttons["Share"].waitForExistence(timeout: 2), "the reader's own is never shared")
    }

    /// Another word is looked for among everything, and a search that led to a Collection or a Program is kept.
    @MainActor
    func testAnotherWordSearchesEverythingAndWhatWasOpenedIsKept() {
        let app = launchToMake()
        openACollection("Morning walk", in: app)
        app.tabBars.buttons["Search"].tap()
        let field = app.searchFields["Programs and texts"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("morning\n")
        let collection = app.buttons["Morning walk, No Programs"]
        XCTAssertTrue(collection.waitForExistence(timeout: 10), "the reader's own Collection is not found")
        app.buttons["Programs"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Programs"].firstMatch.isSelected)

        field.tap()
        field.typeText(" walk\n")
        XCTAssertTrue(app.buttons["All"].firstMatch.waitForExistence(timeout: 5))
        let isAll = expectation(
            for: NSPredicate { _, _ in app.buttons["All"].firstMatch.isSelected }, evaluatedWith: nil
        )
        wait(for: [isAll], timeout: 5)

        collection.tap()
        XCTAssertTrue(app.buttons["Add Program"].waitForExistence(timeout: 5))
        app.navigationBars.buttons["Back"].tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["morning walk"].waitForExistence(timeout: 5), "the search is not kept")
    }
}
