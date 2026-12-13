import XCTest

final class MyWirdUITests: XCTestCase {
    @MainActor
    func testAProgramIsAddedThenRemovedAndPutBack() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "6801", "-coordinate", "21.4225,39.8262", "-AppleLanguages", "(en)",
        ]
        app.launch()

        let chip = app.buttons["Upon breaking fast"]
        XCTAssertTrue(chip.waitForExistence(timeout: 10))

        app.buttons["Add Program"].tap()
        let field = app.searchFields["Search Programs"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("leaving the home")
        let row = app.switches["Remembrance when leaving the home"]
        row.switches.firstMatch.tap()
        XCTAssertEqual(row.value as? String, "1")
        app.buttons["Close"].firstMatch.tap()
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Remembrance when leaving the home"].waitForExistence(timeout: 5))

        chip.press(forDuration: 1)
        app.buttons["Remove from My Wird"].tap()
        XCTAssertTrue(chip.waitForNonExistence(timeout: 5))
        app.buttons["Undo"].tap()
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
    }

    @MainActor
    func testTheWirdIsPutInOrderAndRemovedFrom() {
        putInOrderAndRemove(textSize: "UICTContentSizeCategoryL", hasHandle: true)
    }

    @MainActor
    func testTheWirdIsPutInOrderAtTheLargestText() {
        putInOrderAndRemove(textSize: "UICTContentSizeCategoryAccessibilityXXXL", hasHandle: false)
    }

    @MainActor
    func testAProgramTakesTheReadersOwnTimeAndKeepsItThroughUndo() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "2701", "-coordinate", "21.4225,39.8262", "-AppleLanguages", "(en)",
        ]
        app.launch()
        let page = app.navigationBars["Time and Reminder"], own = app.switches["Your Own Time"].firstMatch
        let kept = app.buttons["Morning, Your time: at Fajr"].firstMatch

        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 10))
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.buttons["Remove Morning"].waitForExistence(timeout: 5))
        app.buttons["Morning, At Fajr"].firstMatch.tap()
        XCTAssertTrue(own.waitForExistence(timeout: 5))
        own.switches.firstMatch.tap()
        page.buttons.firstMatch.tap()
        XCTAssertTrue(kept.waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5))

        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Morning'")).firstMatch
        card.press(forDuration: 1)
        app.buttons["Time and Reminder"].tap()
        XCTAssertTrue(page.waitForExistence(timeout: 5))
        XCTAssertEqual(own.value as? String, "1")
        app.swipeUp()
        app.buttons["Remove from My Wird"].tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 5))
        app.buttons["Undo"].tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        app.buttons["Edit"].tap()
        XCTAssertTrue(kept.waitForExistence(timeout: 5))
    }

    /// A Program of two Practices, the first said three times. Its count is kept while the reader is away.
    @MainActor
    func testAProgramIsCountedLeftGoneOnWithAndReadToItsEnd() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-selectPrograms", "10501", "-AppleLanguages", "(en)"]
        app.launch()
        func button(_ words: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        }
        let program = app.buttons["While returning from travel"], back = app.navigationBars.buttons["Today’s Wird"]

        XCTAssertTrue(program.waitForExistence(timeout: 10))
        program.tap()
        XCTAssertTrue(button("Practice 1 of 2").waitForExistence(timeout: 5))
        button("Count, 0 of 3").tap()
        XCTAssertTrue(button("Count, 1 of 3").waitForExistence(timeout: 5))
        back.tap()

        let begun = button("While returning from travel, Continue, Practice 1 of 2")
        XCTAssertTrue(begun.waitForExistence(timeout: 5))
        begun.tap()
        XCTAssertTrue(button("Count, 1 of 3").waitForExistence(timeout: 5))
        button("Count, 1 of 3").tap()
        button("Count, 2 of 3").tap()
        XCTAssertTrue(button("Practice 2 of 2").waitForExistence(timeout: 5), "a count reached goes on to the next")
        XCTAssertTrue(button("Count, 3 of 3").exists)
        button("Practice 2 of 2").tap()
        XCTAssertTrue(app.buttons["Read Again"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        XCTAssertTrue(program.waitForExistence(timeout: 5), "said to its end, it is at hand again")
        app.buttons["History"].tap()
        XCTAssertTrue(button("While returning from travel, Said").waitForExistence(timeout: 5))
    }

    @MainActor
    func testWhatWasSaidIsInHistoryWhereItIsGoneOnWithAndRemoved() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "9501,6801", "-begun", "9501", "-said", "6801", "-AppleLanguages", "(en)",
        ]
        app.launch()
        func row(_ name: String, in rows: XCUIElementQuery) -> XCUIElement {
            rows.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        }
        let begun = row("When mounting an animal or any means of transport, Begun", in: app.buttons)
        let said = row("Upon breaking fast, Said", in: app.buttons)

        XCTAssertTrue(app.buttons["History"].waitForExistence(timeout: 10))
        app.buttons["History"].tap()
        XCTAssertTrue(begun.waitForExistence(timeout: 5))
        begun.press(forDuration: 1)
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["Practice 2 of 5"].waitForExistence(timeout: 5) || app.otherElements.matching(
            NSPredicate(format: "label CONTAINS 'Practice 2 of 5' OR value CONTAINS 'Practice 2 of 5'")
        ).firstMatch.exists)
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(said.waitForExistence(timeout: 5))
        said.tap()
        XCTAssertTrue(app.staticTexts["In My Wird"].waitForExistence(timeout: 5), "a row opens its Program's page")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(said.waitForExistence(timeout: 5))
        said.swipeLeft()
        app.buttons["Remove"].tap()
        XCTAssertTrue(app.staticTexts["Remove from History?"].waitForExistence(timeout: 5))
        app.buttons["Remove from History"].firstMatch.tap()
        XCTAssertTrue(said.waitForNonExistence(timeout: 5))
        XCTAssertTrue(begun.exists)
    }

    @MainActor
    private func putInOrderAndRemove(textSize: String, hasHandle: Bool) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "6801,201", "-AppleLanguages", "(en)",
            "-UIPreferredContentSizeCategoryName", textSize,
        ]
        app.launch()

        let first = app.buttons["Remove Upon breaking fast"], second = app.buttons["Remove When wearing a garment"]
        let done = app.buttons["Done"], question = app.buttons["Discard Changes"]
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 10))
        app.buttons["Edit"].tap()
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        XCTAssertLessThan(first.frame.minY, second.frame.minY)
        XCTAssertFalse(done.isEnabled)

        let grip = { (name: String) in
            hasHandle ? app.buttons["Reorder \(name)"] : app.staticTexts[name].firstMatch
        }
        drag(grip("When wearing a garment"), above: grip("Upon breaking fast"))
        let moved = expectation(for: NSPredicate { _, _ in second.frame.minY < first.frame.minY }, evaluatedWith: nil)
        wait(for: [moved], timeout: 5)

        second.tap()
        XCTAssertTrue(second.waitForNonExistence(timeout: 5))
        app.buttons["Close"].tap()
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        app.buttons["Keep Editing"].tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
        XCTAssertTrue(first.exists)
        let bar = app.navigationBars["Edit My Wird"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        bar.press(forDuration: 0.05, thenDragTo: bar.withOffset(CGVector(dx: 0, dy: 500)))
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        question.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))

        app.buttons["Edit"].tap()
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        XCTAssertLessThan(first.frame.minY, second.frame.minY)
        second.tap()
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))

        app.buttons["Edit"].tap()
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertFalse(second.exists)
        first.tap()
        XCTAssertTrue(first.waitForNonExistence(timeout: 5))
        app.buttons["Add Program"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Add Program"].waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Add Program"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Upon breaking fast"].exists)
    }

    @MainActor
    private func drag(_ row: XCUIElement, above other: XCUIElement) {
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 1, thenDragTo: other.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)),
            withVelocity: .slow, thenHoldForDuration: 1
        )
    }

    @MainActor
    func testAProgramIsReadFromAddProgram() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-AppleLanguages", "(en)"]
        app.launch()
        app.buttons["Add Program"].firstMatch.tap()
        let waking = app.switches.matching(NSPredicate(format: "label BEGINSWITH 'Waking'")).firstMatch
        XCTAssertTrue(waking.waitForExistence(timeout: 10))
        waking.press(forDuration: 1)
        app.buttons["Go to Program"].tap()
        XCTAssertTrue(app.buttons["Read"].waitForExistence(timeout: 5))
        app.buttons["Read"].tap()
        XCTAssertTrue(app.navigationBars.staticTexts["Practice 1 of 4"].waitForExistence(timeout: 5))
    }
}
