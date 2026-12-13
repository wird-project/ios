import XCTest

/// A share of a reading, read in each of the three views: the second juzʾ of the month's thirty.
final class QuranShareUITests: XCTestCase {
    override func setUpWithError() throws {
        try needsQuran()
    }

    @MainActor
    private func launchedAtTheCard(_ more: String...) -> (XCUIApplication, XCUIElement) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-coordinate", placeWhereItIsNine, "-readInShares", "1", "-AppleLanguages", "(en)",
        ] + more
        app.launch()
        app.tabBars.buttons["Qur’an"].tap()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'The Whole Qur’an'")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        return (app, card)
    }

    @MainActor
    private func place(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts["The Whole Qur’an, \(words)"]
    }

    @MainActor
    private func turn(_ app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)))
    }

    @MainActor
    private func choose(_ view: String, in app: XCUIApplication) {
        XCTAssertTrue(app.buttons["More"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["More"].firstMatch.tap()
        app.buttons["Themes & Settings"].firstMatch.tap()
        app.buttons[view].tap()
        app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last?.tap()
    }

    @MainActor
    func testInPageATurnMarksThePageLeftAndDoneReadsTheShare() {
        let (app, card) = launchedAtTheCard()
        card.tap()
        choose("Page", in: app)
        XCTAssertTrue(place("Page 1 of 20", in: app).waitForExistence(timeout: 5))
        turn(app)
        XCTAssertTrue(place("Page 2 of 20", in: app).waitForExistence(timeout: 5))
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(place("Page 1 of 19", in: app).waitForExistence(timeout: 5), "it goes on where it was left")

        app.buttons["More"].firstMatch.tap()
        app.buttons["Contents"].firstMatch.tap()
        let outside = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ali \\'Imran, 200 āyāt'")).firstMatch
        XCTAssertTrue(outside.waitForExistence(timeout: 5))
        XCTAssertFalse(outside.isEnabled, "a sūrah outside the share opens nothing")
        app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last?.tap()

        app.buttons["More"].firstMatch.tap()
        app.buttons["Search the Qur’an"].firstMatch.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("41")
        app.buttons["Page 41, Al-Baqarah, Juzʾ 2"].firstMatch.tap()
        XCTAssertTrue(place("Page 19 of 19", in: app).waitForExistence(timeout: 5))
        turn(app)
        XCTAssertTrue(app.buttons["Read Again"].waitForExistence(timeout: 5))
        let again = app.buttons["Read Again"]
        // Off its round end, where the sign of the share's last āyah stands under the box.
        again.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.97)).tap()
        XCTAssertTrue(place("Page 1 of 19", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Back to Page 23"].exists)
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertFalse(card.label.contains("Juzʾ 3"), "a jump to the end reads nothing")
    }

    @MainActor
    func testTheEndOfAShareLeadsToAProgramAndBackLeavesBoth() {
        let (app, card) = launchedAtTheCard("-selectPrograms", "2701")
        card.tap()
        choose("Page", in: app)
        XCTAssertTrue(place("Page 1 of 20", in: app).waitForExistence(timeout: 5))
        app.buttons["More"].firstMatch.tap()
        app.buttons["Search the Qur’an"].firstMatch.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("41")
        app.buttons["Page 41, Al-Baqarah, Juzʾ 2"].firstMatch.tap()
        XCTAssertTrue(place("Page 20 of 20", in: app).waitForExistence(timeout: 5))
        turn(app)
        let morning = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Morning'")).firstMatch
        XCTAssertTrue(morning.waitForExistence(timeout: 5))
        morning.tap()
        let first = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Practice 1 of '")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5), "its words open over the share")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Read Again"].waitForExistence(timeout: 5))
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.hasSuffix("Read"), "what is gone on from is read: \(card.label)")
    }

    @MainActor
    func testInScrollATouchMarksUpToTheAyahAndAnotherTakesItBack() {
        let (app, card) = launchedAtTheCard()
        let unread = card.label
        let ayah = app.buttons.matching(NSPredicate(format: "label CONTAINS 'foolish among the people'")).firstMatch
        let touch = {
            XCTAssertTrue(ayah.waitForExistence(timeout: 5))
            ayah.tap()
            app.buttons["Back"].firstMatch.tap()
            XCTAssertTrue(card.waitForExistence(timeout: 5))
        }

        card.tap()
        choose("Scroll", in: app)
        touch()
        XCTAssertTrue(card.label.contains("Juzʾ 1 to Juzʾ 2"), card.label)

        card.tap()
        XCTAssertTrue(place("Page 1 of 20", in: app).waitForExistence(timeout: 5))
        app.scrollViews.firstMatch.swipeDown(velocity: .slow)
        touch()
        XCTAssertEqual(card.label, unread)
    }

    /// A Program opens in Lines until another view is chosen.
    @MainActor
    func testInLinesATouchMarksTheAyahAndASwipeOnlyPassesIt() {
        let (app, card) = launchedAtTheCard()
        let ayah = { (number: Int) in app.staticTexts["Al-Baqarah \(number)"] }
        let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        card.tap()
        XCTAssertTrue(ayah(142).waitForExistence(timeout: 5))
        middle.tap()
        XCTAssertTrue(ayah(143).waitForExistence(timeout: 5))
        // It is longer than the screen: the first swipe shows the rest of it.
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(ayah(144).waitForExistence(timeout: 5))

        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(ayah(143).waitForExistence(timeout: 5), "only the āyah touched was read")
    }

    @MainActor
    func testTheCardsMenuLeadsToTheProgram() {
        let (app, card) = launchedAtTheCard()
        card.press(forDuration: 1)
        XCTAssertTrue(app.buttons["Edit Program"].waitForExistence(timeout: 5))
        app.buttons["Open Program"].tap()
        XCTAssertTrue(app.staticTexts["The Whole Qur’an"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Juzʾ 2"].waitForExistence(timeout: 5), "the shares still to read")
    }
}
