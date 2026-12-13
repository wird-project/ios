import XCTest

/// What is set on the way to a new Program is still there after going back, and a photo can be chosen for it.
final class MakingStepsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// At a large text, where Custom opens each of its lists on a page of its own.
    @MainActor
    func testTheDaysAndTheNameChosenAreThereAfterGoingBack() {
        let app = launchToMake(textSize: "UICTContentSizeCategoryAccessibilityM")
        startOneDhikr(from: "Adhkar", in: app)
        firstDhikr(in: app).tap()
        tap("Next", in: app)
        XCTAssertTrue(app.buttons["Make Program"].waitForExistence(timeout: 5))
        let name = app.textFields.firstMatch
        scroll(to: name, in: app)
        name.tap()
        name.typeText(" of mine\n")
        let named = name.value as? String
        tap("Every day, from Fajr until Isha", in: app)

        tap("Days", in: app)
        tap("Custom", in: app)
        tap("Days of the Week", in: app)
        tap("Monday", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        let week = starting("Days of the Week", in: app)
        XCTAssertTrue(week.waitForExistence(timeout: 5), "Custom closed as a preset")
        tap("Days", in: app)
        tap("Custom", in: app)
        XCTAssertTrue(week.waitForExistence(timeout: 5))
        XCTAssertTrue(week.label.contains("Monday"), "a second touch on Custom cleared its days: \(week.label)")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(starting("Mondays", in: app).waitForExistence(timeout: 5), "the days went away")
        for _ in 1 ... 5 where !name.isHittable {
            app.swipeDown()
        }
        XCTAssertEqual(name.value as? String, named)
    }

    @MainActor
    func testTheAyatTypedAreThereAfterGoingBack() throws {
        try needsQuran()
        let app = launchToMake()
        startOneDhikr(from: "The Qur’an", in: app)
        tap("Āyāt", in: app)
        tap("Al-Baqarah", in: app)
        let from = app.textFields["Āyāt, from"], until = app.textFields["Āyāt, to"]
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "the first field is ready to type in")
        from.typeText("1")
        until.tap()
        until.typeText("5")
        tap("Next", in: app)
        XCTAssertTrue(app.buttons["Make Program"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(until.waitForExistence(timeout: 5))
        XCTAssertEqual([from.value as? String, until.value as? String], ["1", "5"])
        XCTAssertTrue(app.buttons["Next"].isEnabled)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    /// A page opened while the picker is still closing loses its safe area, and its title stands under the clock.
    @MainActor
    func testAPhotoChosenOpensToBeFittedBelowTheStatusBar() {
        let app = launchToMake()
        startOneDhikr(from: "Adhkar", in: app)
        firstDhikr(in: app).tap()
        tap("Next", in: app)
        tap("Make Program", in: app)
        app.buttons["More"].firstMatch.tap()
        tap("Change Picture…", in: app)
        tap("Add Photo", in: app)
        tap("Choose Photo", in: app)
        let photo = app.scrollViews.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 15))
        photo.tap()

        let title = app.staticTexts["Move and Scale"]
        XCTAssertTrue(title.waitForExistence(timeout: 15))
        XCTAssertGreaterThan(title.frame.minY, 60)
        let choose = app.buttons["Choose"]
        XCTAssertLessThan(choose.frame.maxY, app.frame.maxY - 30)
        choose.tap()
        XCTAssertTrue(app.buttons["Your Photo"].waitForExistence(timeout: 5))
    }

    // MARK: - Steps

    @MainActor
    private func startOneDhikr(from kind: String, in app: XCUIApplication) {
        openACollection("Friday", in: app)
        tap("Add Program", in: app)
        tap("One Dhikr or Duʿāʾ", in: app)
        tap(kind, in: app)
    }

    @MainActor
    private func starting(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        let step = app.buttons["Make Program"]
        for _ in 1 ... 12 where !(element.exists && element.isHittable)
            || (step.exists && element.frame.intersects(step.frame))
        {
            app.swipeUp(velocity: .slow)
        }
    }

    @MainActor
    private func tap(_ words: String, in app: XCUIApplication) {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
        _ = button.waitForExistence(timeout: 5)
        scroll(to: button, in: app)
        button.tap()
    }
}

@MainActor
extension XCTestCase {
    func launchToMake(textSize: String = "UICTContentSizeCategoryL") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-AppleLanguages", "(en)", "-UIPreferredContentSizeCategoryName", textSize,
        ]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Library"].waitForExistence(timeout: 10))
        return app
    }

    func openACollection(_ name: String, in app: XCUIApplication) {
        goToMyCollections(in: app)
        app.buttons["New Collection"].firstMatch.tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        app.textFields["Name"].typeText(name)
        app.buttons["Done"].tap()
        let made = app.buttons["\(name), No Programs"]
        XCTAssertTrue(made.waitForExistence(timeout: 5))
        made.tap()
    }

    func chooseToMake(_ way: String, in app: XCUIApplication) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", way)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
    }

    func firstDhikr(in app: XCUIApplication) -> XCUIElement {
        XCTAssertTrue(app.navigationBars["Adhkar"].waitForExistence(timeout: 5))
        return app.collectionViews.buttons.element(boundBy: 2)
    }

    func goToMyCollections(in app: XCUIApplication) {
        app.tabBars.buttons["Library"].tap()
        let mine = app.buttons["My Collections, Programs you put together"]
        if !mine.waitForExistence(timeout: 2) {
            app.tabBars.buttons["Library"].tap()
        }
        XCTAssertTrue(mine.waitForExistence(timeout: 5))
        mine.tap()
    }
}
