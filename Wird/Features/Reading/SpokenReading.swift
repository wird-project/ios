import SwiftUI
import WirdDomain
import WirdUI

/// What VoiceOver says of each Practice and does on its counter, the same in Lines, Scroll and Page.
struct SpokenReading {
    let opening: ReadingOpening
    let reading: ProgramReading
    let focus: AccessibilityFocusState<Int?>.Binding
    let locale: Locale
    let act: (ReadingAct, Int) -> Void

    private var practices: [Practice] { opening.practices }

    /// «Practice 3 of 24, Not yet complete».
    func place(of index: Int) -> Text {
        opening.progress(at: index).isCompleted
            ? Text("Practice \((index + 1).written(in: locale)), complete")
            : Text("\(opening.place(of: index, in: locale)), \(Text("Not yet complete"))")
    }

    func counter(at index: Int, _ words: PracticeWords) -> Counter {
        let (practice, progress) = (practices[index], opening.progress(at: index))
        let count = opening.spokenCount(at: index, in: locale)
        let isNew = reading.arrival != .counted && index == reading.current
        return Counter(
            index: index,
            label: isNew ? Text("\(arrival(at: index, words)), \(count)") : count,
            hint: practice.hint(after: progress),
            focus: focus,
            touch: { act(.touch, index) },
            next: index + 1 < practices.count || !reading.isEnded ? { act(.next, index) } : nil,
            previous: index > 0 ? { act(.previous, index) } : nil,
            finishing: Finishing(practice, after: progress),
            finish: { act(.finish, index) }
        )
    }

    /// What is said before the count until the first touch, and once the Program's name before it.
    private func arrival(at index: Int, _ words: PracticeWords) -> Text {
        let beginning = words.opening(in: locale)
        let place = practices.count > 1 ? Text("\(opening.place(of: index, in: locale)), \(beginning)") : beginning
        guard reading.arrival == .entered,
              let name = opening.program.display(arabicUI: locale.language.languageCode == .arabic)
        else { return place }
        return Text("\(Text.name(name)), \(place)")
    }

    /// VoiceOver is brought to the count only once the view, which moves for half a second, has it on the screen.
    func focusOnCounter() async {
        try? await Task.sleep(for: .seconds(0.8))
        if !Task.isCancelled {
            focus.wrappedValue = reading.current
        }
    }
}
