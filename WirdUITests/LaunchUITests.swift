import XCTest

final class LaunchUITests: XCTestCase {
    @MainActor
    func testTheAppOpensOnItsThreeTabs() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-AppleLanguages", "(en)"]
        app.launch()

        XCTAssertTrue(app.tabBars.buttons["Today"].waitForExistence(timeout: 10))
        for tab in ["Library", "Qur’an"] {
            XCTAssertTrue(app.tabBars.buttons[tab].exists, tab)
        }
        XCTAssertFalse(app.tabBars.buttons["Search"].exists, "the Library and the Qur’an search what they hold")
    }

    @MainActor
    func testNobodyEntersWithoutTheQuran() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-quranWait", "offline", "-AppleLanguages", "(en)"]
        app.launch()

        XCTAssertTrue(app.staticTexts["No internet connection"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Try Again"].exists)
        XCTAssertFalse(app.tabBars.buttons["Today"].exists)
    }

    @MainActor
    func testDataThatDoesNotOpenIsSaidAndTriedAgain() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-failsToOpen", "3", "-AppleLanguages", "(en)"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Wird Didn’t Open"].waitForExistence(timeout: 10))
        let tryAgain = app.buttons["Try Again"]
        for _ in 1 ... 3 where tryAgain.exists {
            tryAgain.tap()
        }
        XCTAssertTrue(app.tabBars.buttons["Today"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testAChangeThatIsNotSavedIsSaidOverTheSheetThatMadeIt() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-savesNothing", "-AppleLanguages", "(en)"]
        app.launch()

        app.tabBars.buttons["Library"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'My Collections'")).firstMatch.tap()
        app.buttons["New Collection"].tap()
        let name = app.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.typeText("Friday")
        app.buttons["Done"].firstMatch.tap()

        let alert = app.alerts["Not Saved"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Try Again"].tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "it was still not saved, and nothing said so")
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5))
        XCTAssertTrue(
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Friday'")).firstMatch.exists,
            "what was typed went away"
        )
    }

    @MainActor
    func testAReminderSwitchedOffIsNotGiven() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-firstOpenAt", "remind", "-firstOpenChose", "2701",
            "-AppleLanguages", "(en)",
        ]
        app.launch()

        let switched = app.switches["Morning, At Fajr"]
        XCTAssertTrue(switched.waitForExistence(timeout: 10))
        switched.switches.firstMatch.tap()
        app.buttons["Continue"].tap()
        let morning = app.staticTexts["Morning"]
        XCTAssertTrue(morning.waitForExistence(timeout: 10))
        morning.press(forDuration: 1)
        app.buttons["Time and Reminder"].tap()
        let reminder = app.switches["First reminder"]
        XCTAssertTrue(reminder.waitForExistence(timeout: 5))
        XCTAssertEqual(reminder.value as? String, "0")
    }

    /// With nothing chosen the place and the reminders are passed over, and the end still waits for the Qurʾān.
    @MainActor
    func testNothingChosenEndsAtTheWaitAndGoesBack() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-firstOpenAt", "lines", "-firstOpenChose", "", "-quranWait", "offline",
            "-AppleLanguages", "(en)",
        ]
        app.launch()

        XCTAssertTrue(app.buttons["Step 4 of 6"].waitForExistence(timeout: 10))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["No internet connection"].waitForExistence(timeout: 10))
        tapLine(5, of: app.buttons["Step 6 of 6"])
        XCTAssertTrue(app.staticTexts["No internet connection"].exists, "a step passed over does nothing")
        app.buttons["Step 6 of 6"].tap()
        XCTAssertTrue(
            app.buttons["Step 4 of 6"].waitForExistence(timeout: 10),
            "the lines as one button go back one step"
        )
        tapLine(3, of: app.buttons["Step 4 of 6"])
        XCTAssertTrue(app.staticTexts["Choose your wird"].waitForExistence(timeout: 10))
        tapLine(4, of: app.buttons["Step 3 of 6"])
        XCTAssertTrue(app.buttons["Step 3 of 6"].exists, "a later line does nothing, even after going back")
        XCTAssertEqual(app.switches["Morning, From Fajr until Dhuhr"].firstMatch.value as? String, "0")
    }

    @MainActor
    func testTheFirstOpenWelcomesWithTheVerseAndComesBackUntilItIsDone() throws {
        try needsQuran()
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .location)
        app.launchArguments = ["-uiTesting", "-firstOpen", "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Unquestionably, by the remembrance of Allāh hearts are assured., Ar-Ra'd 13:28"]
            .waitForExistence(timeout: 10))

        app.terminate()
        app.launchArguments = ["-uiTesting", "-firstOpenGoesOn", "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 10))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["A wird is the portion you keep"].waitForExistence(timeout: 10))
        app.buttons["Continue"].tap()

        let evening = app.switches["Evening, From Asr until Isha"].firstMatch
        XCTAssertTrue(evening.waitForExistence(timeout: 10))
        XCTAssertEqual(app.switches["Morning, From Fajr until Dhuhr"].firstMatch.value as? String, "1")
        evening.switches.firstMatch.tap()
        XCTAssertEqual(evening.value as? String, "0")
        let quran = app.switches["Qur’an reading, Any time of the day"].firstMatch
        quran.switches.firstMatch.tap()
        XCTAssertEqual(quran.value as? String, "1")
        app.buttons["Each Day, 1 Page"].tap()
        app.buttons["2 Pages"].tap()
        XCTAssertTrue(app.buttons["Each Day, 2 Pages"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()

        let text = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "I seek the forgiveness of Allah"))
            .firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Continue"].isEnabled, "nobody has to count to go on")
        text.tap()
        XCTAssertEqual(text.value as? String, "1 of 3")
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.staticTexts["Your location stays on this phone."].waitForExistence(timeout: 10))
        app.buttons["Continue"].tap()
        allowIfAsked("Allow While Using App")
        let morning = app.switches["Morning, At Fajr"]
        XCTAssertTrue(morning.waitForExistence(timeout: 10))
        XCTAssertFalse(app.switches["Evening, At Asr"].exists)
        app.buttons["Continue"].tap()
        allowIfAsked("Allow")
        XCTAssertTrue(app.tabBars.buttons["Today"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Morning"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Evening"].exists)
        XCTAssertTrue(app.staticTexts["Qur’an reading"].exists)

        app.staticTexts["Morning"].press(forDuration: 1)
        app.buttons["Time and Reminder"].tap()
        let reminder = app.switches["First reminder"]
        XCTAssertTrue(reminder.waitForExistence(timeout: 5))
        XCTAssertEqual(reminder.value as? String, "1")
    }

    /// Touches the first open's line of a step, where a finger would: the six are one stop to VoiceOver.
    @MainActor private func tapLine(_ step: Int, of lines: XCUIElement) {
        lines.coordinate(withNormalizedOffset: CGVector(dx: (Double(step) - 0.5) / 6, dy: 0.5)).tap()
        _ = lines.wait(for: \.exists, toEqual: false, timeout: 2)
    }
}
