import XCTest

/// Programs of the reader's own, made, copied, changed and deleted in the Library.
final class MakingUITests: XCTestCase {
    @MainActor
    func testAProgramIsMadeChangedAndDeleted() {
        let app = launchToMake()
        openACollection("Friday", in: app)

        app.buttons["Add Program"].firstMatch.tap()
        chooseToMake("Several Adhkar", in: app)
        XCTAssertTrue(app.navigationBars["New Program"].buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled, "there is nothing in it yet")
        addADhikr(in: app)
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        let name = app.textFields["Name"]
        name.tap()
        name.typeText("Before sleep\n")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Read"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Before sleep"].exists)

        app.buttons["Edit"].tap()
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled, "nothing is changed yet")
        name.tap()
        name.typeText(" and after\n")
        app.buttons["Close"].tap()
        app.buttons["Discard Changes"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Before sleep"].waitForExistence(timeout: 5))
        app.buttons["Edit"].tap()
        name.tap()
        name.typeText(" and after\n")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Before sleep and after"].waitForExistence(timeout: 5))

        app.buttons["More"].tap()
        app.buttons["Delete…"].tap()
        app.buttons["Delete Program"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Your Programs appear here."].waitForExistence(timeout: 5))
    }

    /// × and ✓ are the only ways out: the tab bar could drop the changes without a word.
    @MainActor
    func testNothingIsKeptBeforeSaveAndTheTabBarIsAway() {
        let app = launchToMake()
        openACollection("Friday", in: app)
        app.buttons["Add Program"].firstMatch.tap()
        chooseToMake("Several Adhkar", in: app)
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.firstMatch.isHittable)
        addADhikr(in: app) { XCTAssertFalse(app.tabBars.firstMatch.isHittable) }
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        app.buttons["Discard Changes"].firstMatch.tap()
        app.navigationBars.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Your Programs appear here."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.firstMatch.isHittable)
    }

    @MainActor
    func testACopyIsMadeAtSaveAndNotBefore() {
        let app = launchToMake()
        app.tabBars.buttons["Library"].tap()
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", al-Qaḥṭānī")).firstMatch.tap()
        let waking = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Waking,")).firstMatch
        XCTAssertTrue(waking.waitForExistence(timeout: 10))
        waking.tap()
        XCTAssertTrue(app.buttons["More"].waitForExistence(timeout: 5))
        app.buttons["More"].tap()
        app.buttons["Duplicate"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        goToMyCollections(in: app)
        XCTAssertTrue(app.buttons["New Collection"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["My Programs, No Programs"].exists, "the reader did not make it")

        app.navigationBars.buttons["Library"].tap()
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", al-Qaḥṭānī")).firstMatch.tap()
        XCTAssertTrue(waking.waitForExistence(timeout: 5))
        waking.tap()
        app.buttons["More"].tap()
        app.buttons["Duplicate"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Save"].isEnabled, "a copy can be kept as it is")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 5))
        goToMyCollections(in: app)
        XCTAssertTrue(app.buttons["My Programs, 1 Program"].waitForExistence(timeout: 5))
    }

    /// A copy is opened from the Program, read, and deleted on its page over the reading.
    @MainActor
    func testEveryPageOfADeletedProgramCloses() {
        let app = launchToMake()
        app.tabBars.buttons["Library"].tap()
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", al-Qaḥṭānī")).firstMatch.tap()
        let waking = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Waking,")).firstMatch
        XCTAssertTrue(waking.waitForExistence(timeout: 10))
        waking.tap()
        app.buttons["More"].tap()
        app.buttons["Duplicate"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 5))
        app.buttons["Read"].tap()
        XCTAssertTrue(app.buttons["Read"].waitForNonExistence(timeout: 5))
        app.buttons["More"].firstMatch.tap()
        app.buttons["Go to Program"].tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 5))
        app.buttons["More"].tap()
        app.buttons["Delete…"].tap()
        app.buttons["Delete Program"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Edit"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Read"].waitForExistence(timeout: 5), "the Program it was copied from")
    }

    @MainActor
    func testOneDhikrIsMadeInThreeStepsAndDeletedInItsEditor() {
        let app = launchToMake()
        openACollection("Friday", in: app)
        app.buttons["Add Program"].firstMatch.tap()
        chooseToMake("One Dhikr or Duʿāʾ", in: app)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Adhkar'")).firstMatch
            .waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Adhkar'")).firstMatch.tap()
        firstDhikr(in: app).tap()
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 5))
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Make Program"].waitForExistence(timeout: 5))
        app.buttons["Make Program"].tap()
        XCTAssertTrue(app.buttons["Read"].waitForExistence(timeout: 5))

        app.buttons["Edit"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        let delete = app.buttons["Delete Program"]
        for _ in 1 ... 5 where !delete.isHittable {
            app.swipeUp()
        }
        delete.tap()
        app.sheets.buttons["Delete Program"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Your Programs appear here."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.firstMatch.isHittable)
    }

    // MARK: - Steps

    @MainActor
    private func addADhikr(in app: XCUIApplication, onTheWay check: () -> Void = {}) {
        app.buttons["Add Practice"].firstMatch.tap()
        let adhkar = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Adhkar'")).firstMatch
        XCTAssertTrue(adhkar.waitForExistence(timeout: 5))
        check()
        adhkar.tap()
        firstDhikr(in: app).tap()
        XCTAssertTrue(app.buttons["Add"].waitForExistence(timeout: 5))
        app.buttons["Add"].tap()
    }
}
