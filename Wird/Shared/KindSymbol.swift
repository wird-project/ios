import SwiftUI
import WirdDomain

/// The tinted square that leads a kind of text in a list to choose from.
struct KindSymbol<Symbol: View>: View {
    @ViewBuilder let symbol: Symbol

    var body: some View {
        symbol
            .frame(width: 26, height: 26)
            .foregroundStyle(.tint)
            .frame(width: 40, height: 40)
            .background(.tint.opacity(0.12), in: .rect(cornerRadius: Corner.tile))
            .accessibilityHidden(true)
    }
}

extension CorpusSource {
    /// What a Practice from it is called in a list.
    func kind(in locale: Locale) -> String {
        switch self {
        case .quran: String(localized: "kinds.quran", locale: locale)
        case .notes: String(localized: "Note", locale: locale)
        default: String(localized: "Dhikr", locale: locale)
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        HStack {
            KindSymbol { Image(systemName: "text.book.closed") }
            KindSymbol { Image(systemName: "note.text") }
        }
    }
#endif
