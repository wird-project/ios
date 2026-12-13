import SwiftUI
import WirdDomain
import WirdUI

/// Every dhikr the corpus holds, by its words alone, in the book's order. One the Program holds is marked so, and can
/// be added again.
struct AdhkarList: View {
    let held: [Practice]
    let add: (Practice) -> Void

    @Environment(SearchIndex.self) private var index
    @Environment(\.making) private var making
    @Environment(\.locale) private var locale
    @State var search = ""
    @State private var adding: Practice?

    var body: some View {
        let query = SearchQuery(search)
        let found = query.key.isEmpty ? index.texts?.adhkar.map(\.dhikr) : index.texts?.adhkar(query)
        List {
            if found?.isEmpty == true, query.key.isEmpty {
                UnreadText { Task { await index.prepare() } }
            } else if found?.isEmpty == true {
                EmptyWords(
                    title: "No Results for “\(search)”",
                    line: "Searched adhkar only. Check the spelling, or try another word."
                )
                .listRowBackground(Color.clear)
            } else {
                list(found ?? [])
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search Adhkar")
        .saysFound(said(found?.count ?? 0), typed: found == nil ? "" : query.key)
        .navigationDestination(item: $adding) {
            AddingPage(practice: $0, add: add).environment(\.making, making)
        }
        .navigationTitle("Adhkar")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func said(_ count: Int) -> String {
        count == 0
            ? nothingFound(search, "Searched adhkar only. Check the spelling, or try another word.", in: locale)
            : String(localized: "\(count) adhkar", locale: locale)
    }

    private func list(_ found: [DhikrText]) -> some View {
        Section {
            ForEach(found) { dhikr in
                Button {
                    adding = Practice(adding: .dhikr(dhikrID: dhikr.id))
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        DhikrWords(dhikr: dhikr)
                        if held.contains(where: { $0.selection == .dhikr(dhikrID: dhikr.id) }) {
                            InThisProgram()
                        }
                    }
                }
            }
        } header: {
            Text(
                making == nil
                    ? "Tap a dhikr to set its count, then add it."
                    : "Tap a dhikr to choose it. Its count comes next."
            )
            .font(.footnote)
            .textCase(nil)
        }
    }
}

/// A dhikr by its words alone: its meaning in English, else the Arabic, the found words marked.
struct DhikrWords: View {
    let dhikr: DhikrText
    var typed = ""

    @Environment(Corpus.self) private var corpus
    @Environment(\.underlinesFound) private var underlinesFound

    var body: some View {
        let text = corpus.language == .english ? dhikr.translation ?? dhikr.arabic : dhikr.arabic
        let isArabic = text == dhikr.arabic
        Excerpt(words: Text(marked(text, isArabic: isArabic)), lines: 2)
            .foregroundStyle(Color(.label))
            .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
    }

    private func marked(_ text: String, isArabic: Bool) -> AttributedString {
        let shown = SearchText.excerpt(of: text, for: typed)
        var words = isArabic ? ArabicText.languageTagged(shown) : AttributedString(shown)
        words.mark(typed, isArabic: isArabic, underlined: underlinesFound)
        return words
    }
}
