import Foundation
import Testing
import WirdDomain

/// The reader's reminder: its bounds, and the text a store keeps.
struct ReminderTests {
    @Test func everyFieldOfAReminderSurvivesTheTextAStoreKeeps() throws {
        var checked = 0

        for original in Self.shapes {
            let json = try original.storedJSON
            #expect(
                try Reminder(storedJSON: json) == original,
                "a field was dropped between writing the column and reading it back"
            )
            checked += 1
        }

        #expect(checked > 3, "the sweep read \(checked) shapes — an empty sweep passes every assertion in it")
    }

    @Test func aColumnHoldingSomethingElseIsNotHalfReadIntoAReminder() {
        for json in ["", #"{"isQuiet":"deafening"}"#] {
            #expect(throws: DecodingError.self) { try Reminder(storedJSON: json) }
        }
    }

    @Test func aReminderStaysInsideTheMinutesItMayBeSetTo() {
        let late = Reminder(first: 90, second: 30)
        #expect(late.first == 60 && late.second == -5, "a second reminder may never stand at or after the end")
        let early = Reminder(first: -90, second: -90)
        #expect(early.first == -60 && early.second == -60)
    }

    private static let shapes: [Reminder] = [
        Reminder(),
        Reminder(first: -20, second: -5, isQuiet: true, skipsIfRead: false, words: "WHAT THE READER WROTE"),
        Reminder(first: 0, second: -10),
        Reminder(second: -30, words: ""),
        Reminder(first: 60, isQuiet: true),
    ]
}
