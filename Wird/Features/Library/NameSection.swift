import SwiftUI
import WirdDomain

/// A Program's name and the reader's own line about it.
struct NameFields: View {
    @Binding var name: String
    @Binding var summary: String
    /// What it goes by while nothing is typed.
    let taken: String

    @FocusState private var isTyping: Bool

    var body: some View {
        LabeledField("Name") {
            TextField("Name", text: $name, prompt: Text(verbatim: taken))
                .focused($isTyping)
                .submitLabel(.done)
        }
        LabeledField("Description") {
            TextField(
                "Description", text: $summary, prompt: Text("A line for yourself, if you want one"), axis: .vertical
            )
            .focused($isTyping)
            .submitLabel(.done)
            .onChange(of: summary) {
                // A field of several lines takes Done for a new line.
                if summary.contains("\n") {
                    summary.removeAll { $0 == "\n" }
                    isTyping = false
                }
            }
        }
    }
}

/// The names in Edit Program, with what an unnamed one goes by, or what a copy is a copy of.
struct NameSection: View {
    @Binding var draft: ProgramDraft
    /// Its first Practice's words, where it has one.
    let taken: String?
    let original: String?

    @Environment(\.locale) private var locale

    var body: some View {
        Section {
            NameFields(
                name: $draft.name, summary: $draft.summary,
                taken: taken ?? String(localized: "Untitled Program", locale: locale)
            )
        } footer: {
            if let original {
                Text(verbatim: original)
            } else if draft.keptName == nil, taken != nil {
                Text("Named after its first Practice until you type a name.")
            }
        }
    }
}
