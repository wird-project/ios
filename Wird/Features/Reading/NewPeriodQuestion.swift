import SwiftUI
import WirdDomain

/// A reading in shares the last period left unfinished, and the share it reached.
struct NewPeriodQuestion {
    let program: Program
    let entry: MyWirdEntry?
    let door: ReadingDoor
    /// Whether «Mark as Read» asked it, so that its answer marks the share and opens nothing.
    let marks: Bool
    let unfinished: Sitting
    let part: String
    let resets: Schedule.Reset
    let isKhatm: Bool

    var title: LocalizedStringResource {
        switch resets {
        case .weekly: "A New Week Has Begun"
        case .yearly: "A New Year Has Begun"
        default: "A New Month Has Begun"
        }
    }
}

extension View {
    /// Asks where a reading the last period left goes on from, then opens the muṣḥaf there or marks the share read.
    func newPeriodQuestion(
        _ question: Binding<NewPeriodQuestion?>,
        opens mushaf: Binding<MushafOpening?>
    ) -> some View {
        modifier(NewPeriodAlert(question: question, mushaf: mushaf))
    }
}

private struct NewPeriodAlert: ViewModifier {
    @Binding var question: NewPeriodQuestion?
    @Binding var mushaf: MushafOpening?

    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale

    func body(content: Content) -> some View {
        content.alert(
            Text(question?.title ?? "A New Month Has Begun"),
            isPresented: Binding { question != nil } set: {
                if !$0 {
                    question = nil
                }
            },
            presenting: question
        ) { asked in
            Button("Continue from \(asked.part)") {
                mushaf = openings.answer(asked, goingOn: true)
            }
            Button(asked.isKhatm ? "Start from Al-Fātiḥah" : "Start Over") {
                mushaf = openings.answer(asked, goingOn: false)
            }
        } message: { asked in
            let name = asked.program.name(in: locale)
            if asked.isKhatm {
                Text("You reached \(asked.part) in “\(name)”. Continue from there, or start again from the beginning?")
            } else {
                Text("You reached \(asked.part) in “\(name)”. Continue from there, or start again from its beginning?")
            }
        }
    }
}
