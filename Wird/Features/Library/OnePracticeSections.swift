import SwiftUI
import WirdDomain

/// A Program's one text, changed on Edit Program itself: a second makes the list.
struct OnePracticeSections: View {
    @Binding var practice: Practice
    let words: PracticeWords
    let add: () -> Void

    var body: some View {
        PracticeText(practice: $practice, words: words) { EditorHeading("Practice") }
        CountSection(practice: $practice)
        Section {
            AddPracticeButton(action: add)
        } footer: {
            Text("Add another to say several, one after the other.")
        }
    }
}

/// A Qurʾān Reading, which keeps its text as it was made: only how much each time changes.
struct ReadingSections: View {
    @Binding var practice: Practice
    let words: PracticeWords

    var body: some View {
        Section {
            PracticeCard(practice: practice, words: words)
        } header: {
            EditorHeading("What to Read")
        } footer: {
            Text("What it reads stays as you made it. For another reading, make a new Program.")
        }
        if practice.share == nil {
            CountSection(practice: $practice)
        } else {
            ShareSection(practice: $practice)
        }
    }
}

struct AddPracticeButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Add Practice", systemImage: "plus.circle.fill")
        }
    }
}
