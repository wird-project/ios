import XCTest

final class ReminderUITests: XCTestCase {
    /// Today comes forward from wherever the app was left, a sheet of another tab included, with the reminder's own
    /// Program first.
    @MainActor
    func testATouchedReminderOpensTodayWithItsProgramFirst() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-selectPrograms", "2501,2701", "-remind", "2501",
            "-coordinate", placeWhereItIsNine, "-AppleLanguages", "(en)",
        ]
        app.launch()
        allowIfAsked("Allow While Using App")
        allowIfAsked("Allow")
        func open(_ program: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(program), Until Dhuhr")).firstMatch
        }
        let morning = open("Morning"), reminded = open("After Fajr Prayer")
        XCTAssertTrue(reminded.waitForExistence(timeout: 10))
        XCTAssertLessThan(morning.frame.minX, reminded.frame.minX)
        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(reminded.waitForNonExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'My Collections'")).firstMatch.tap()
        app.buttons["New Collection"].firstMatch.tap()
        let sheet = app.navigationBars["New Collection"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))

        XCUIDevice.shared.press(.home)
        let banner = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            .descendants(matching: .any)["NotificationShortLookView"]
        XCTAssertTrue(banner.waitForExistence(timeout: 15))
        banner.tap()

        XCTAssertTrue(reminded.waitForExistence(timeout: 10))
        XCTAssertLessThan(reminded.frame.minX, morning.frame.minX)
        XCTAssertFalse(sheet.exists)
    }
}
