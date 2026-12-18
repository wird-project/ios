import XCTest

/// The screens in Arabic. The other tests ask for English words, so a sentence left in English, or one whose number did
/// not come, is seen only here. Arabic is never typed in a test: the app's own words are read from its catalog.
final class ArabicUITests: XCTestCase {
    @MainActor
    func testTodayAndItsPagesAreSaidInArabic() throws {
        let app = launched([
            "-selectPrograms", "6801,2701,2801,11901", "-begun", "2701", "-said", "6801", "-history",
            "-coordinate", "21.4225,39.8262",
        ])
        let edit = try button("Edit", in: app)
        XCTAssertTrue(edit.waitForExistence(timeout: 10))
        let tabs = try ["Today", "Library", "Qur’an"].map { try app.tabBars.buttons[arabic($0)].frame.minX }
        XCTAssertEqual(tabs, tabs.sorted(by: >), "the tabs go from right to left")
        try assertIsArabic(app, "Today")

        edit.tap()
        XCTAssertTrue(try button("Add Program", in: app).waitForExistence(timeout: 5))
        try assertIsArabic(app, "Edit My Wird")
        try button("Add Program", in: app).tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5))
        try assertIsArabic(app, "Add Program")
        try close(app)
        try close(app)

        try button("History", in: app).tap()
        XCTAssertTrue(edit.waitForNonExistence(timeout: 5))
        try assertIsArabic(app, "History")
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        try button("Settings", in: app).tap()
        XCTAssertTrue(app.navigationBars[try arabic("Settings")].waitForExistence(timeout: 5))
        try assertIsArabic(app, "Settings")
        app.swipeUp()
        try assertIsArabic(app, "the end of Settings")
    }

    @MainActor
    func testTheLibraryAndItsPagesAreSaidInArabic() throws {
        let app = launched(["-selectPrograms", "2701", "-coordinate", "21.4225,39.8262"])
        try app.tabBars.buttons[arabic("Library")].tap()
        let notes = try button(startingWith: "My Notes", in: app)
        XCTAssertTrue(notes.waitForExistence(timeout: 10))
        try assertIsArabic(app, "Library")

        // The first shipped Collection stands after the reader's own, and its first Program is the first one listed.
        let rows = app.scrollViews.firstMatch.buttons
        let place = rows.allElementsBoundByIndex.firstIndex { $0.label == notes.label }
        rows.element(boundBy: try XCTUnwrap(place) + 1).tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(notes.waitForNonExistence(timeout: 5))
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        try assertIsArabic(app, "a Collection")
        app.cells.buttons.firstMatch.tap()
        XCTAssertTrue(search.waitForNonExistence(timeout: 5))
        try assertIsArabic(app, "a Program")
        try button("Read", in: app).tap()
        XCTAssertTrue(try button("More", in: app).waitForExistence(timeout: 5))
        try assertIsArabic(app, "reading")
        try button("More", in: app).tap()
        let themes = try button("Themes & Settings", in: app)
        XCTAssertTrue(themes.waitForExistence(timeout: 5))
        try assertIsArabic(app, "the menu of reading")
        themes.tap()
        XCTAssertTrue(app.sliders.firstMatch.waitForExistence(timeout: 5))
        try assertIsArabic(app, "Themes & Settings")
    }

    @MainActor
    func testTheReadersOwnPagesAreSaidInArabic() throws {
        let app = launched(["-coordinate", "21.4225,39.8262"])
        try app.tabBars.buttons[arabic("Library")].tap()
        let notes = try button(startingWith: "My Notes", in: app)
        XCTAssertTrue(notes.waitForExistence(timeout: 10))
        notes.tap()
        XCTAssertTrue(app.navigationBars[try arabic("My Notes")].waitForExistence(timeout: 5))
        try assertIsArabic(app, "My Notes")
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        try button(startingWith: "My Collections", in: app).tap()
        let new = try button("New Collection", in: app)
        XCTAssertTrue(new.waitForExistence(timeout: 5))
        try assertIsArabic(app, "My Collections")
        new.tap()
        let name = app.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        try assertIsArabic(app, "New Collection")
        name.typeText("1")
        try button("Done", in: app).tap()
        let made = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1'")).firstMatch
        XCTAssertTrue(made.waitForExistence(timeout: 5))
        made.tap()
        XCTAssertTrue(made.waitForNonExistence(timeout: 5))
        try assertIsArabic(app, "a Collection of the reader's own")
    }

    @MainActor
    func testTheQuranAndTheLibrarysSearchAreSaidInArabic() throws {
        try needsQuran()
        let app = launched([])
        try app.tabBars.buttons[arabic("Qur’an")].tap()
        for list in ["Juzʾ", "Sūrahs"] {
            try app.segmentedControls.buttons[arabic(list)].tap()
            try assertIsArabic(app, "\(list) of the Qurʾān")
        }
        // Under the switch, a juzʾ's heading and then its first sūrah.
        let switchFoot = app.segmentedControls.firstMatch.frame.maxY
        app.scrollViews.firstMatch.buttons.allElementsBoundByIndex.filter { $0.frame.minY > switchFoot }[1].tap()
        let more = try button("More", in: app)
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        try assertIsArabic(app, "the muṣḥaf")
        more.tap()
        let contents = try button("Contents", in: app)
        XCTAssertTrue(contents.waitForExistence(timeout: 5))
        try assertIsArabic(app, "the muṣḥaf's menu")
        contents.tap()
        XCTAssertTrue(app.segmentedControls.firstMatch.waitForExistence(timeout: 5))
        try assertIsArabic(app, "Contents")
        try close(app)
        try close(app)

        try app.tabBars.buttons[arabic("Library")].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        try assertIsArabic(app, "the Library")
        field.tap()
        field.typeText("2:255\n")
        XCTAssertTrue(app.cells.buttons.firstMatch.waitForExistence(timeout: 5))
        try assertIsArabic(app, "what the Library's search found")
    }

    @MainActor
    func testTheFirstOpenIsSaidInArabic() throws {
        try needsQuran()
        for step in ["welcome", "wird", "choose", "lines", "place", "remind"] {
            let app = launched(["-firstOpenAt", step, "-firstOpenChose", "2701", "-coordinate", "21.4225,39.8262"])
            XCTAssertTrue(try button("Continue", in: app).waitForExistence(timeout: 10), step)
            try assertIsArabic(app, step)
        }
    }

    @MainActor
    private func launched(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"] + arguments
        app.launch()
        return app
    }

    @MainActor
    private func close(_ app: XCUIApplication) throws {
        app.buttons.matching(identifier: try arabic("Close")).allElementsBoundByIndex.last?.tap()
    }

    @MainActor
    private func button(_ english: String, in app: XCUIApplication) throws -> XCUIElement {
        try app.buttons[arabic(english)].firstMatch
    }

    @MainActor
    private func button(startingWith english: String, in app: XCUIApplication) throws -> XCUIElement {
        try app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", arabic(english))).firstMatch
    }

    /// The names that Arabic keeps as they are: the iPhone's, and those of whom the app thanks in Settings.
    private static let names = ["iPhone", "Quran Foundation", "quran.com", "quran-ws", "QUL", "Tarteel", "CC BY"]

    /// Nothing on the screen is in Latin letters but `names`, and no sentence shows the place of a word
    /// that did not come.
    @MainActor
    private func assertIsArabic(_ app: XCUIApplication, _ screen: String) throws {
        var said: Set<String> = []
        func holdsKeyboard(_ element: any XCUIElementSnapshot) -> Bool {
            element.elementType == .keyboard || element.children.contains(where: holdsKeyboard)
        }
        func read(_ element: any XCUIElementSnapshot) {
            // The keyboard and the language's name beside it are the phone's own, in the phone's language.
            guard element.elementType != .keyboard, element.elementType != .window || !holdsKeyboard(element)
            else { return }
            said.formUnion([element.label, element.title, element.placeholderValue, element.value as? String]
                .compactMap(\.self))
            // VoiceOver stops at a button as one, and says its label.
            if element.elementType != .button {
                element.children.forEach(read)
            }
        }
        try read(app.snapshot())
        XCTAssertGreaterThan(said.count, 3, screen)
        let left = said.filter { words in
            Self.names.reduce(words) { $0.replacingOccurrences(of: $1, with: "") }.contains(/[A-Za-z%]/)
        }
        XCTAssertEqual(left.sorted(), [], screen)
    }

    /// The app's Arabic for its own English words.
    private func arabic(_ english: String) throws -> String {
        let catalog = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Wird/Resources/Localizable.xcstrings")
        let entries = try JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any]
        var entry = entries?["strings"] as? [String: Any]
        for key in [english, "localizations", "ar", "stringUnit"] {
            entry = entry?[key] as? [String: Any]
        }
        return try XCTUnwrap(entry?["value"] as? String, english)
    }
}
