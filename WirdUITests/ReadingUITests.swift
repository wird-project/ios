import XCTest

/// A Program said in each of the three views: five Practices, the third and the fourth said three times.
final class ReadingUITests: XCTestCase {
    @MainActor
    private func opened(in view: String, _ more: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "9501", "-reading.view.program", view, "-AppleLanguages", "(en)",
        ] + more
        app.launch()
        let program = app.buttons["When mounting an animal or any means of transport"]
        XCTAssertTrue(program.waitForExistence(timeout: 10))
        program.tap()
        XCTAssertTrue(app.navigationBars.buttons["Today’s Wird"].waitForExistence(timeout: 5))
        return app
    }

    /// The bar, where it names a Practice.
    @MainActor
    private func place(_ number: Int, in app: XCUIApplication) -> XCUIElement {
        app.navigationBars.descendants(matching: .any)
            .matching(NSPredicate(format: "value == 'Practice \(number) of 5'")).firstMatch
    }

    @MainActor
    private func go(to number: Int, in app: XCUIApplication) {
        app.buttons["More"].firstMatch.tap()
        app.buttons["Contents"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label ENDSWITH '\(number) of 5'")).firstMatch.tap()
        XCTAssertTrue(place(number, in: app).waitForExistence(timeout: 5))
    }

    @MainActor
    private func button(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }

    @MainActor
    private func text(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }

    @MainActor
    func testAHoldOnTheWordsOpensTheirMenuAndCountsNothing() {
        for view in ["lines", "scroll", "page"] {
            let app = opened(in: view)
            text("With the Name of Allah", in: app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 1.2)
            XCTAssertTrue(app.buttons["Copy"].waitForExistence(timeout: 5), "no menu in \(view)")
            XCTAssertTrue(app.buttons["Share"].exists)
            app.buttons["Copy"].tap()
            let uncounted = app.navigationBars.staticTexts["Practice 1 of 5"]
            XCTAssertTrue(uncounted.waitForExistence(timeout: 5), "the hold counted in \(view)")
            app.terminate()
        }
    }

    @MainActor
    func testAReadingStaysOpenWhenItsProgramLeavesMyWird() {
        let app = opened(in: "lines")
        app.buttons["More"].firstMatch.tap()
        app.buttons["Go to Program"].tap()
        let inMyWird = app.switches.matching(NSPredicate(format: "label BEGINSWITH 'In My Wird'")).firstMatch
        XCTAssertTrue(inMyWird.waitForExistence(timeout: 5))
        inMyWird.switches.firstMatch.tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5), "nothing puts it back")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(place(1, in: app).waitForExistence(timeout: 5), "an empty screen")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(place(2, in: app).waitForExistence(timeout: 5), "it is still counted")
    }

    @MainActor
    func testTheEndOffersTheReadingOfTheQuranFirstAndComesBackFromIt() throws {
        try needsQuran()
        let app = opened(in: "lines", "-readInShares", "0", "-coordinate", placeWhereItIsNine)
        for (number, count) in [1, 1, 3, 3, 1].enumerated() {
            XCTAssertTrue(place(number + 1, in: app).waitForExistence(timeout: 5))
            for _ in 1 ... count {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
        }
        let share = button("The Whole Qur’an", in: app)
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        share.tap()
        let back = app.navigationBars.buttons["Back"]
        XCTAssertTrue(back.waitForExistence(timeout: 10), "the muṣḥaf opens at the share")
        back.tap()
        XCTAssertTrue(app.buttons["Read Again"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testInLinesAHeldRingCompletesAndTheEndNamesWhatIsLeft() {
        let app = opened(in: "lines")
        go(to: 3, in: app)
        button("Count, 0 of 3", in: app).coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 17, dy: 17)).press(forDuration: 2.4)
        XCTAssertTrue(place(4, in: app).waitForExistence(timeout: 5), "a ring held to its end goes on")

        app.swipeUp()
        XCTAssertTrue(place(5, in: app).waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertTrue(app.buttons["Later"].waitForExistence(timeout: 5))
        button("Finish Practice 1", in: app).tap()
        XCTAssertTrue(place(1, in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Later"].waitForNonExistence(timeout: 5))

        go(to: 3, in: app)
        app.scrollViews.buttons.matching(identifier: "More").allElementsBoundByIndex.first { $0.isHittable }?.tap()
        app.buttons["Restart"].tap()
        XCTAssertTrue(app.alerts["Restart Count?"].waitForExistence(timeout: 5), "a count is not lost unasked")
        app.alerts.buttons["Restart"].tap()
        XCTAssertTrue(button("Count, 0 of 3", in: app).waitForExistence(timeout: 5))
    }

    @MainActor
    func testInScrollTheListGoesWhereItIsToldAndTheBarFollowsIt() {
        let app = opened(in: "scroll")
        let second = text("Glory is to Him", in: app), last = text("Glory is to You", in: app)
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        XCTAssertTrue(second.isHittable)
        go(to: 5, in: app)
        XCTAssertTrue(last.isHittable, "Contents brings the Practice up")
        XCTAssertFalse(second.isHittable)

        app.swipeDown()
        XCTAssertTrue(place(5, in: app).waitForNonExistence(timeout: 5), "the bar follows the list")
    }

    @MainActor
    func testInScrollATouchCountsTheOneTouchedAndACompleteOneIsLeftAlone() {
        let app = opened(in: "scroll")
        go(to: 3, in: app)
        let third = app.staticTexts["of 3"].firstMatch
        XCTAssertTrue(third.waitForExistence(timeout: 5))
        // Where it stands now: once it is complete its words are others.
        let point = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: third.frame.midX, dy: third.frame.midY))
        for _ in 1 ... 3 {
            point.tap()
        }
        XCTAssertTrue(app.staticTexts["Count reached"].waitForExistence(timeout: 5))
        point.tap()
        XCTAssertTrue(app.staticTexts["Count reached"].exists)
        XCTAssertTrue(place(3, in: app).exists, "nothing moves")
    }

    /// In Arabic the book is turned the other way.
    @MainActor
    func testInPageTheEndComesPastTheLastPageInArabic() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "9501", "-reading.view.program", "page", "-AppleLanguages", "(ar)",
        ]
        app.launch()
        let program = app.buttons.matching(NSPredicate(format: "label CONTAINS 'الدابة'")).firstMatch
        XCTAssertTrue(program.waitForExistence(timeout: 10))
        program.tap()
        let later = app.buttons["لاحقًا"]
        for page in 1 ... 5 {
            XCTAssertFalse(later.waitForExistence(timeout: 1), "page \(page) is not the end")
            app.swipeRight()
        }
        XCTAssertTrue(later.waitForExistence(timeout: 5))
    }

    @MainActor
    func testInPageTheEndComesPastTheLastPage() {
        let app = opened(in: "page")
        XCTAssertTrue(place(1, in: app).waitForExistence(timeout: 5))
        app.swipeLeft()
        XCTAssertTrue(place(2, in: app).waitForExistence(timeout: 5))
        go(to: 5, in: app)
        app.swipeLeft()
        XCTAssertTrue(app.buttons["Later"].waitForExistence(timeout: 5))
        XCTAssertTrue(button("Finish Practice 1", in: app).exists)
        app.swipeRight()
        XCTAssertTrue(place(4, in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Later"].waitForNonExistence(timeout: 5))
    }
}
