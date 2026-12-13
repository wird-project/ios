import SwiftUI
import WirdDomain

/// Scroll: every Practice one under the other. A touch counts the Practice touched, and one that is complete is left
/// alone.
struct ScrollReading: View {
    let opening: ReadingOpening
    @Binding var reading: ProgramReading
    /// Room kept free under the last Practice for the end box.
    let foot: CGFloat
    let words: (Practice) -> PracticeWords
    /// Whether the Program's name stands at the top of the list, so the bar need not say it.
    let namesProgram: (Bool) -> Void
    let act: (ReadingAct, Int) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @ShownLinesSetting private var shown
    @State private var onScreen: Set<Int> = []
    @AccessibilityFocusState private var counter: Int?

    var body: some View {
        TextColumn(
            ids: Array(opening.practices.indices), current: reading.current, move: reading.moves, foot: foot,
            motion: reduceMotion ? nil : .smooth(duration: 0.6), settled: settle, row: row
        )
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top < 40 } action: { _, top in
            namesProgram(top)
        }
        .onScrollTargetVisibilityChange(idType: Int.self, threshold: 0.2) { onScreen = Set($0) }
        // Only where the list goes by itself: VoiceOver moves it too, as it reads on.
        .task(id: reading.moves) { await spoken.focusOnCounter() }
    }

    private var spoken: SpokenReading {
        SpokenReading(opening: opening, reading: reading, focus: $counter, locale: locale, act: act)
    }

    /// The Practice touched last, or gone to, stays the one said while it is on the screen. The last ones never reach
    /// the top.
    private func settle(at top: Int) {
        if !onScreen.contains(reading.current) {
            reading.rest(at: top)
        }
    }

    @ViewBuilder private func row(_ index: Int) -> some View {
        if index == 0 {
            Text(verbatim: opening.program.name(in: locale))
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.vertical, 16)
                .accessibilityAddTraits(.isHeader)
        }
        TextDivider()
        block(index)
    }

    private func block(_ index: Int) -> some View {
        let (practice, progress) = (opening.practices[index], opening.progress(at: index))
        let words = words(practice)
        let menu = PracticeMenu(at: index, of: opening, words: words, act: act)
        return VStack(alignment: .leading, spacing: 8) {
            text(index, shown.of(words))
                .contentShape(.rect)
                .onTapGesture { act(.touch, index) }
                .contextMenu { menu.held.foregroundColor(nil) }
            if words.didNotOpen {
                UnreadText { act(.readAgain, index) }
            }
            HStack(spacing: 16) {
                CountLine(
                    practice: practice, progress: progress,
                    hold: RingHold(count: { act(.touch, index) }, complete: { act(.finish, index) })
                )
                .contentShape(.rect)
                .onTapGesture { act(.touch, index) }
                .modifier(spoken.counter(at: index, words))
                menu.equatable()
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 24)
        .opacity(progress.isCompleted && practice.touch(after: progress) == nil ? .faded(in: contrast) : 1)
    }

    private func text(_ index: Int, _ words: PracticeWords) -> some View {
        let main = words.main ?? 0
        return VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: (index + 1).written(in: locale))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.readingTextSmall)
                .accessibilityLabel(spoken.place(of: index))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 12) {
                words.basmalahLine
                ForEach(words.lines.indices, id: \.self) {
                    PracticeLine(
                        line: words.lines[$0], isQuran: words.origin == .quran, size: $0 < main ? .second : .scroll
                    )
                }
            }
        }
    }
}
