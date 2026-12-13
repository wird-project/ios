import XCTest

@MainActor
extension XCTestCase {
    /// Answers iPhone's own question where it is asked; a simulator that answered before is not asked again.
    func allowIfAsked(_ answer: String) {
        let button = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[answer]
        if button.waitForExistence(timeout: 3) {
            button.tap()
        }
    }
}
