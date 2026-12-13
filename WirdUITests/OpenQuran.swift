import XCTest

/// The way into the muṣḥaf, by Al-Baqarah.
@MainActor
extension XCTestCase {
    func launchedAtTheSurahs() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons["Qur’an"].tap()
        app.segmentedControls.buttons["Sūrahs"].tap()
        return app
    }

    /// Its row in the list, once the muṣḥaf stands over it.
    @discardableResult
    func openAlBaqarah(in app: XCUIApplication) -> XCUIElement {
        let surah = app.buttons["Al-Baqarah, 286 āyāt, 2"]
        XCTAssertTrue(surah.waitForExistence(timeout: 10))
        surah.tap()
        let covered = expectation(for: NSPredicate { _, _ in !surah.exists || !surah.isHittable }, evaluatedWith: nil)
        wait(for: [covered], timeout: 5)
        return surah
    }

    func turnThePage(in app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)))
    }

    /// The Qur'an read freely opens in Page.
    func chooseScroll(in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["Al-Baqarah, Juzʾ 1, Page 2 of 604"].waitForExistence(timeout: 5))
        app.buttons["More"].firstMatch.tap()
        app.buttons["Themes & Settings"].firstMatch.tap()
        app.buttons["Scroll"].tap()
        app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last?.tap()
    }
}
