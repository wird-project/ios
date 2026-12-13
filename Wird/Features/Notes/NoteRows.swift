import SwiftUI
import WirdDomain

/// A Note in a list: its title, then the start of its words.
struct NoteRow: View {
    let note: NoteText

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if note.title.isEmpty {
                    Text("Untitled Note").foregroundStyle(.secondary)
                } else {
                    Text(verbatim: note.title)
                }
            }
            .font(.body)
            if let line = note.body.split(whereSeparator: \.isNewline).first {
                Text(verbatim: String(line))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 12)
    }
}

/// A Note found: its title, then the sentence that holds the word, the word marked, in two lines that fade.
struct FoundInNotes: View {
    let note: NoteText
    let typed: String

    @Environment(\.underlinesFound) private var underlinesFound

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(marked(note.title.isEmpty ? String(localized: "Untitled Note") : note.title)).font(.body)
            if !note.body.isEmpty {
                Excerpt(
                    words: Text(marked(SearchText.fromSentence(of: note.body, holding: typed))).font(.subheadline)
                        .foregroundStyle(.secondary),
                    lines: 2
                )
            }
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    private func marked(_ text: String) -> AttributedString {
        var words = AttributedString(text)
        words.mark(typed, isArabic: false, underlined: underlinesFound)
        return words
    }
}
