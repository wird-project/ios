import XCTest

final class SettingsUITests: XCTestCase {
    /// The prayer times follow the method and the angles typed, and a Program that reminds is listed and opens its own
    /// page, where it is removed and had back.
    @MainActor
    func testTheMethodIsChangedAndAReminderIsOpened() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-coordinate", "21.4225,39.8262", "-selectPrograms", "101", "-remind", "101",
            "-AppleLanguages", "(en)",
        ]
        app.launch()
        allowIfAsked("Allow")
        app.buttons["Settings"].tap()
        func starting(_ words: String) -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
        }
        XCTAssertTrue(starting("Method").waitForExistence(timeout: 10))
        let fajr = starting("Fajr, ")
        XCTAssertTrue(fajr.exists)
        let before = fajr.label

        starting("Method").tap()
        app.buttons["Your Own Angles"].tap()
        let angle = app.textFields["Fajr Angle"]
        XCTAssertTrue(angle.waitForExistence(timeout: 5))
        angle.tap()
        let cleared = String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4)
        angle.typeText(cleared + "1")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["From 8 to 25 degrees"].waitForExistence(timeout: 5))
        XCTAssertEqual(angle.value as? String, "18")
        XCTAssertEqual(fajr.label, before, "an angle that cannot be chosen moved the times")
        angle.tap()
        angle.typeText(cleared + "12")
        app.buttons["Done"].firstMatch.tap()
        let followed = NSPredicate { _, _ in starting("Fajr, ").label != before }
        wait(for: [expectation(for: followed, evaluatedWith: nil)], timeout: 5)

        app.swipeUp(velocity: .slow)
        let reminder = starting("Waking")
        XCTAssertTrue(reminder.waitForExistence(timeout: 5))
        reminder.tap()
        XCTAssertTrue(app.navigationBars["Time and Reminder"].waitForExistence(timeout: 5))

        app.swipeUp()
        app.buttons["Remove from My Wird"].tap()
        let undo = app.navigationBars["Settings"].buttons["Undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "nothing puts it back")
        XCTAssertTrue(reminder.waitForNonExistence(timeout: 5))
        undo.tap()
        XCTAssertTrue(reminder.waitForExistence(timeout: 5), "its reminder is lost")
    }
}
