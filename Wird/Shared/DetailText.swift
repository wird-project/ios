import SwiftUI

extension Text {
    /// A row's small details on one line, or each on its own at the largest text. VoiceOver pauses between them and
    /// reads no dot.
    static func detail(_ line: String, isLarge: Bool) -> Text {
        Text(verbatim: isLarge ? line.replacing(" · ", with: "\n").replacing("\u{060C} ", with: "\n") : line)
            .accessibilityLabel(Text(verbatim: line.replacing(" · ", with: ", ")))
    }
}
