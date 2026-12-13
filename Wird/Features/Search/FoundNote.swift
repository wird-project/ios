import SwiftUI
import WirdDomain
import WirdStore

/// A Note found: that it is the reader's own and where it is kept, then its words, the found ones marked.
struct FoundNote: View {
    let note: NoteText
    let typed: String

    @Environment(NoteStore.self) private var notes
    @Environment(\.underlinesFound) private var underlinesFound

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let set = notes.set(holding: note.id) {
                Text(dotted: "note.place \(set.name)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Excerpt(words: Text(words), lines: 2)
                .foregroundStyle(Color(.label))
        }
    }

    private var words: AttributedString {
        let text = [note.title, note.body].filter { !$0.isEmpty }.joined(separator: "\n")
        var words = AttributedString(SearchText.excerpt(of: text, for: typed))
        words.mark(typed, isArabic: false, underlined: underlinesFound)
        return words
    }
}
