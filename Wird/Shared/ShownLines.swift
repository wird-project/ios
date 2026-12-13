import SwiftUI
import WirdUI

/// Which lines the reader wants in English. The Arabic stands where there is no translation to show.
struct ShownLines: Equatable {
    var arabic = true
    var translation = true
    var transliteration = true

    func of(_ words: PracticeWords) -> PracticeWords {
        let hasTranslation = translation && words.lines.contains { $0.kind == .translation }
        var shown = words
        shown.lines = words.lines.filter { line in
            switch line.kind {
            case .arabic: arabic || !hasTranslation
            case .translation: translation
            case .transliteration: transliteration
            case .note: true
            }
        }
        return shown
    }
}

/// The lines the reader wants of a Program's words, as it is set now.
@propertyWrapper struct ShownLinesSetting: DynamicProperty {
    @AppStorage(SettingKey.arabic) private var arabic = true
    @AppStorage(SettingKey.translation) private var translation = true
    @AppStorage(SettingKey.transliteration) private var transliteration = true

    var wrappedValue: ShownLines {
        ShownLines(arabic: arabic, translation: translation, transliteration: transliteration)
    }
}
