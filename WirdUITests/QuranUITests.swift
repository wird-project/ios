import XCTest

final class QuranUITests: XCTestCase {
    override func setUpWithError() throws {
        try needsQuran()
    }

    @MainActor
    func testAPageReadOnIsContinuedOnce() {
        let app = launchedAtTheSurahs()

        let continued = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Continue Reading, Al-Baqarah ' AND label ENDSWITH 'Page 3'")
        )

        let surah = openAlBaqarah(in: app)
        XCTAssertTrue(app.staticTexts["Al-Baqarah, Juzʾ 1, Page 2 of 604"].waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(surah.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Continue Reading"].exists)

        openAlBaqarah(in: app)
        turnThePage(in: app)
        XCTAssertTrue(app.staticTexts["Al-Baqarah, Juzʾ 1, Page 3 of 604"].waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Continue Reading"].waitForExistence(timeout: 5))
        XCTAssertEqual(continued.count, 1)

        openAlBaqarah(in: app)
        turnThePage(in: app)
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Continue Reading"].waitForExistence(timeout: 5))
        XCTAssertEqual(continued.count, 1)
    }

    @MainActor
    func testAJumpFromContentsLeavesThePlaceAndCanBeTakenBack() {
        let app = launchedAtTheSurahs()
        let openContents = {
            app.buttons["More"].tap()
            app.buttons["Contents"].tap()
        }
        let jump = {
            openContents()
            let surah = app.buttons["Ali 'Imran, 200 āyāt, Page 50, 3"]
            XCTAssertTrue(surah.waitForExistence(timeout: 5))
            surah.tap()
            XCTAssertTrue(app.staticTexts["Ali 'Imran, Juzʾ 3, Page 50 of 604"].waitForExistence(timeout: 5))
        }

        openAlBaqarah(in: app)
        turnThePage(in: app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
        XCTAssertTrue(app.staticTexts["Al-Baqarah, Juzʾ 1, Page 3 of 604"].waitForExistence(timeout: 5))

        jump()
        app.buttons["Back to Page 3"].tap()
        XCTAssertTrue(app.staticTexts["Al-Baqarah, Juzʾ 1, Page 3 of 604"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Back to Page 3"].exists)

        jump()
        turnThePage(in: app)
        XCTAssertTrue(app.staticTexts["Ali 'Imran, Juzʾ 3, Page 51 of 604"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Back to Page 3"].exists)

        openContents()
        app.segmentedControls.containing(.button, identifier: "Bookmarks").buttons["Juzʾ"].tap()
        let here = app.buttons.matching(NSPredicate(format: "label CONTAINS 'You’re here, page 51'")).firstMatch
        XCTAssertTrue(here.waitForExistence(timeout: 5))
        XCTAssertTrue(here.isHittable)
        app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last?.tap()
        XCTAssertTrue(here.waitForNonExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()

        let continued = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Continue Reading, '"))
        XCTAssertTrue(continued.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(continued.count, 1, "the newest place alone")
        XCTAssertTrue(continued.firstMatch.label.hasPrefix("Continue Reading, Ali 'Imran "))
        XCTAssertTrue(continued.firstMatch.label.hasSuffix(", Page 51"))
    }

    @MainActor
    func testAnAyahHeldShowsItsTranslationAndIsBookmarked() {
        let app = launchedAtTheSurahs()
        openAlBaqarah(in: app)
        let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let hold = { (item: String) in
            middle.press(forDuration: 1)
            XCTAssertTrue(app.buttons[item].waitForExistence(timeout: 5))
            app.buttons[item].tap()
        }

        hold("Translation")
        XCTAssertTrue(app.staticTexts["Āyah 3 of 286"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Saheeh International"].exists)
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["Āyah 4 of 286"].waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Āyah 4 of 286"].waitForNonExistence(timeout: 5))

        let bookmarks = { (kept: Bool) in
            app.buttons["More"].firstMatch.tap()
            app.buttons["Contents"].tap()
            app.buttons["Bookmarks"].tap()
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Al-Baqarah 3, Page 2'")).firstMatch
            XCTAssertTrue(
                kept ? row.waitForExistence(timeout: 5) : app.staticTexts["No Bookmarks"].waitForExistence(timeout: 5)
            )
            app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last?.tap()
        }
        hold("Add Bookmark")
        bookmarks(true)
        hold("Remove Bookmark")
        bookmarks(false)
    }

    @MainActor
    func testReadingGoesOnFromTheAyahTouchedAtItsEnd() {
        let app = launchedAtTheSurahs()
        let surah = openAlBaqarah(in: app)
        let tile = app.buttons
            .matching(NSPredicate(format: "label == 'Continue Reading, Al-Baqarah 1, Page 2'")).firstMatch
        let close = {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
            XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 5))
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(surah.waitForExistence(timeout: 5))
        }
        close()
        XCTAssertFalse(app.staticTexts["Continue Reading"].exists)

        surah.tap()
        XCTAssertTrue(surah.waitForNonExistence(timeout: 5) || !surah.isHittable)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1)
        XCTAssertTrue(app.buttons["Copy"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["I Stopped Here"].exists, "read freely the place is kept by itself")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap()
        XCTAssertTrue(app.buttons["Copy"].waitForNonExistence(timeout: 5))

        // Al-Fātiḥah's first āyah, on the page before, comes before this one.
        let first = app.descendants(matching: .any).matching(NSPredicate(format: "value == '1'")).element(boundBy: 1)
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap()
        close()
        XCTAssertTrue(app.staticTexts["Continue Reading"].waitForExistence(timeout: 5))
        XCTAssertTrue(tile.exists)
    }

    @MainActor
    func testScrollIsLeftAtTheAyahAtItsTop() {
        let app = launchedAtTheSurahs()
        openAlBaqarah(in: app)
        chooseScroll(in: app)
        let first = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Āyah 1 of 286'")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        for _ in 0 ..< 4 {
            app.swipeUp()
        }
        XCTAssertTrue(first.waitForNonExistence(timeout: 5))

        app.buttons["More"].firstMatch.tap()
        app.buttons["Themes & Settings"].tap()
        let arabic = app.switches["Arabic"].firstMatch
        XCTAssertTrue(arabic.waitForExistence(timeout: 5))
        arabic.switches.firstMatch.tap()
        XCTAssertFalse(app.switches["Translation"].firstMatch.isEnabled)
        app.buttons["Page"].tap()
        XCTAssertTrue(arabic.waitForNonExistence(timeout: 5))
        app.buttons["Scroll"].tap()
        XCTAssertTrue(arabic.waitForExistence(timeout: 5))
        app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last?.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS ' of 286'")).firstMatch
            .waitForExistence(timeout: 5))
        XCTAssertFalse(first.exists)
        app.buttons["Close"].firstMatch.tap()

        let tile = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Continue Reading, Al-Baqarah '"))
        XCTAssertTrue(tile.firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testTheTabIsSearchedInPlaceAndKeepsWhatWasFound() {
        let app = launchedAtTheSurahs()
        let field = app.searchFields["Sūrah, juzʾ, ḥizb, page or word"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertGreaterThan(field.frame.minY - settings.frame.maxY, 40, "the large title stands over the field")
        field.tap()
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Your Programs"].exists, "the page stays until something is typed")

        field.typeText("20")
        let page = app.buttons["Page 20, Al-Baqarah, Juzʾ 1"]
        XCTAssertTrue(page.waitForExistence(timeout: 5))
        XCTAssertFalse(app.segmentedControls.firstMatch.exists)
        page.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'Page 20 of 604'")).firstMatch
            .waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()

        XCTAssertTrue(page.waitForExistence(timeout: 5), "what was found is still there")
        XCTAssertEqual(field.value as? String, "20")
        close.tap()
        XCTAssertTrue(app.staticTexts["Your Programs"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.segmentedControls.buttons["Sūrahs"].isSelected)
    }

    @MainActor
    func testAGroundDropsTheSheetAndATouchOnThePageOnlyClosesIt() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "8801", "-coordinate", "21.4225,39.8262", "-AppleLanguages", "(en)",
            "-quran.surahs.folded", "0",
        ]
        app.launch()
        let page = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        let title = app.staticTexts["Themes & Settings"].firstMatch
        func openSheet() {
            app.buttons["More"].firstMatch.tap()
            app.buttons["Themes & Settings"].firstMatch.tap()
            XCTAssertTrue(title.waitForExistence(timeout: 5))
        }
        // Page has nothing under the grounds, so its sheet is already as low as it drops.
        func choose(_ ground: String, drops: Bool = true) {
            let top = title.frame.minY
            let tile = app.buttons[ground].firstMatch
            tile.tap()
            XCTAssertTrue(tile.isSelected)
            if drops {
                let dropped = expectation(for: NSPredicate { _, _ in title.frame.minY > top + 40 }, evaluatedWith: nil)
                wait(for: [dropped], timeout: 5)
            }
            page.tap()
            XCTAssertTrue(title.waitForNonExistence(timeout: 5))
        }

        let program = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Dajjal'")).firstMatch
        XCTAssertTrue(program.waitForExistence(timeout: 10))
        program.tap()
        XCTAssertTrue(app.buttons["More"].firstMatch.waitForExistence(timeout: 5))
        openSheet()
        choose("Sand")
        XCTAssertFalse(app.buttons["Read Again"].waitForExistence(timeout: 2))
        app.navigationBars.buttons.firstMatch.tap()

        app.tabBars.buttons["Qur’an"].tap()
        app.segmentedControls.buttons["Sūrahs"].tap()
        openAlBaqarah(in: app)
        let place = app.staticTexts["Al-Baqarah, Juzʾ 1, Page 2 of 604"]
        XCTAssertTrue(place.waitForExistence(timeout: 5))
        openSheet()
        XCTAssertTrue(app.buttons["Sand"].firstMatch.isSelected)
        XCTAssertFalse(app.buttons["Serene"].exists)
        XCTAssertFalse(app.buttons["Picture"].exists, "read freely there is no picture")
        choose("Slate", drops: false)
        XCTAssertTrue(place.exists)
    }
}
