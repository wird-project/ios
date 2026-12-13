import XCTest

/// Search inside the muṣḥaf.
final class MushafSearchUITests: XCTestCase {
    override func setUpWithError() throws {
        try needsQuran()
    }

    @MainActor
    func testSearchFindsByNumberAndByWordAndOpensWhereItWasFound() {
        let app = launchedAtTheSurahs()
        openAlBaqarah(in: app)
        app.buttons["More"].firstMatch.tap()
        app.buttons["Search the Qur’an"].firstMatch.tap()

        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("20")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Juzʾ 20, An-Naml 56 to'")).firstMatch
            .waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Page 20, Al-Baqarah, Juzʾ 1"].exists)
        XCTAssertTrue(app.buttons["Ḥizb 20, At-Tawbah 34 to 92, Page 192"].exists)

        app.buttons["Clear"].tap()
        field.typeText("605")
        XCTAssertTrue(app.staticTexts["No Results for “605”, No sūrah, juzʾ, ḥizb or page has this number."]
            .waitForExistence(timeout: 5))

        app.buttons["Clear"].tap()
        field.typeText("2:255")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Al-Baqarah 255, Page 42'"))
            .firstMatch.waitForExistence(timeout: 5))

        app.buttons["Clear"].tap()
        field.typeText("rain")
        XCTAssertTrue(app.staticTexts["No sūrah or juzʾ is called “rain”."].waitForExistence(timeout: 5))

        field.typeText("n")
        XCTAssertTrue(app.staticTexts["No Results for “rainn”"].waitForExistence(timeout: 5))

        field.typeText(XCUIKeyboardKey.delete.rawValue)
        let found = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '2:19'")).firstMatch
        XCTAssertTrue(found.waitForExistence(timeout: 5))
        found.tap()
        XCTAssertTrue(app.buttons["Back to Page 2"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Al-Baqarah 19, Juzʾ 1, Page 4 of 604"].exists)
    }

    @MainActor
    func testAnAyahFoundInScrollIsLookedUpAndLeftForThePlaceBefore() {
        let app = launchedAtTheSurahs()
        openAlBaqarah(in: app)
        chooseScroll(in: app)
        app.buttons["More"].firstMatch.tap()
        app.buttons["Search the Qur’an"].firstMatch.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Kursi")
        let found = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '2:255'")).firstMatch
        XCTAssertTrue(found.waitForExistence(timeout: 5))
        found.tap()

        let place = { (ayah: Int) in
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Āyah \(ayah) of 286'")).firstMatch
        }
        XCTAssertTrue(place(255).waitForExistence(timeout: 5))
        app.buttons["Back to Page 2"].tap()
        XCTAssertTrue(place(1).waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Back to Page 2"].exists)
    }
}
