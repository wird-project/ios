import SwiftUI
import WirdDomain
import WirdUI

/// Lines: the Practice being said in the middle of the screen, and those before and after it dimmed. A touch anywhere
/// counts, and a swipe goes one on or back.
struct LinesReading: View {
    let opening: ReadingOpening
    @Binding var reading: ProgramReading
    /// How high the end box stands, while it does.
    let box: CGFloat?
    let words: (Practice) -> PracticeWords
    /// Whether the count's line is off the screen.
    let lineHides: (Bool) -> Void
    let act: (ReadingAct, Int) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.colorScheme) private var scheme
    @ShownLinesSetting private var shown
    @ScaledMetric(relativeTo: .title2) private var glimpse: CGFloat = 60
    @AccessibilityFocusState private var counter: Int?

    private var practices: [Practice] { opening.practices }

    var body: some View {
        GeometryReader { proxy in
            ReadingList(
                count: practices.count,
                current: reading.current,
                line: ReadingLine(in: proxy, glimpse: glimpse, box: box),
                hasEnd: !reading.isEnded,
                hasCounter: true,
                touch: { act(.touch, reading.current) },
                swipe: { reading.step($0, among: practices.count) },
                holds: { reading.hold($0) },
                lineHides: lineHides,
                row: row,
                held: { menu.held.foregroundColor(nil) },
                lifted: {
                    let practice = practices[reading.current]
                    PracticePreview(kind: practice.selection.corpus.kind(in: locale), words: words(practice))
                        .environment(\.colorScheme, scheme)
                }
            )
        }
        .task(id: reading.current) { await spoken.focusOnCounter() }
    }

    private var spoken: SpokenReading {
        SpokenReading(opening: opening, reading: reading, focus: $counter, locale: locale, act: act)
    }

    private var menu: PracticeMenu {
        let current = reading.current
        return PracticeMenu(at: current, of: opening, words: words(practices[current]), act: act)
    }

    private func row(_ index: Int, _ current: Int, _ leavesUp: Bool) -> some View {
        let practice = practices[index]
        let words = words(practice)
        return PracticeView(
            practice: practice,
            words: shown.of(words),
            progress: opening.progress(at: index),
            distance: index - current,
            leavesUp: leavesUp,
            place: spoken.place(of: index),
            counter: spoken.counter(at: index, words),
            menu: PracticeMenu(at: index, of: opening, words: words, act: act)
        )
        .equatable()
    }
}
