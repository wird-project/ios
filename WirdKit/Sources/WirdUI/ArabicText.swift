import SwiftUI

/// Arabic words, told to VoiceOver and to the line breaker as Arabic whatever the app's language is.
public enum ArabicText {
    /// `content` with Arabic as its language.
    public static func languageTagged(_ content: String) -> AttributedString {
        var attributed = AttributedString(content)
        attributed.languageIdentifier = "ar"
        return attributed
    }
}

public extension Text {
    /// A name of the corpus or of the reader, said in Arabic by VoiceOver where it is Arabic.
    static func name(_ name: (text: String, isArabic: Bool)) -> Text {
        name.isArabic ? Text(ArabicText.languageTagged(name.text)) : Text(verbatim: name.text)
    }
}

public extension String {
    /// The way its own first letter is read.
    var direction: LayoutDirection {
        let isRightToLeft = unicodeScalars.first(where: \.properties.isAlphabetic)
            .map { (0x0590 ... 0x08FF).contains($0.value) } ?? false
        return isRightToLeft ? .rightToLeft : .leftToRight
    }
}
