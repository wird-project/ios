import SwiftUI
import WirdDomain

/// Page: one Practice a page, turned as a book in the app's language. A touch anywhere counts; the foot holds the ring,
/// the next Practice's first words and the one ⋯.
struct PageReading<Reading: View>: View {
    let opening: ReadingOpening
    @Binding var reading: ProgramReading
    /// Room kept free under the words for the end box.
    let box: CGFloat
    let words: (Practice) -> PracticeWords
    let act: (ReadingAct, Int) -> Void
    /// The reading's own items in the ⋯, between the moves and the Practice's.
    @ViewBuilder let items: Reading

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @ShownLinesSetting private var shown
    /// As wide as the ring, as the ⋯ of Lines and Scroll is.
    @ScaledMetric(relativeTo: .largeTitle) private var menuWidth: CGFloat = 34
    @State private var position: Int?
    @State private var footHeight: CGFloat = 0
    @AccessibilityFocusState private var counter: Int?

    private var practices: [Practice] { opening.practices }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(practices.indices, id: \.self) { index in
                    page(index).containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $position)
        .scrollIndicators(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .onAppear { position = reading.current }
        .onChange(of: reading.current) { _, current in
            guard position != current else { return }
            withAnimation(reduceMotion ? nil : .smooth) { position = current }
        }
        .onChange(of: position) { _, position in
            if let position, position != reading.current {
                reading.move(to: position)
            }
        }
        .onScrollPhaseChange { old, _, context in
            if old == .interacting, pull(context.geometry) > Self.past {
                reading.step(1, among: practices.count)
            }
        }
        .accessibilitySortPriority(1)
        .padding(.bottom, footRoom - underFoot)
        .overlay(alignment: .bottom) {
            if !reading.isEnded {
                foot.onGeometryChange(for: CGFloat.self, of: \.size.height) { footHeight = $0 }
            }
        }
        .accessibilityElement(children: .contain)
        .task(id: reading.current) { await spoken.focusOnCounter() }
    }

    private var spoken: SpokenReading {
        SpokenReading(opening: opening, reading: reading, focus: $counter, locale: locale, act: act)
    }

    /// How far the last page is pulled on before the end comes. The page gives about half of what the finger goes.
    private static var past: CGFloat { 24 }

    /// How far the last page is pulled on, past which there is none. SwiftUI counts from the book's beginning, in
    /// Arabic too.
    private func pull(_ book: ScrollGeometry) -> CGFloat {
        reading.current == practices.count - 1 ? book.visibleRect.maxX - book.contentSize.width : 0
    }

    private func page(_ index: Int) -> some View {
        let words = words(practices[index])
        let lines = shown.of(words)
        let main = lines.main ?? 0
        return ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 16) {
                    lines.basmalahLine.padding(.bottom, -4)
                    ForEach(lines.lines.indices, id: \.self) {
                        PracticeLine(
                            line: lines.lines[$0], isQuran: words.origin == .quran,
                            size: $0 < main ? .second : .largest
                        )
                    }
                }
                .contentShape(.rect)
                .contextMenu { menu(at: index).held.foregroundColor(nil) }
                if words.didNotOpen {
                    UnreadText { act(.readAgain, index) }
                }
                if let source = words.source(in: locale) {
                    Text(verbatim: source)
                        .font(.subheadline)
                        .foregroundStyle(.readingTextSmall)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 8 + box)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .safeAreaPadding(.bottom, underFoot)
        .mask { fading }
        .contentShape(.rect)
        .onTapGesture { act(.touch, reading.current) }
        .accessibilityHidden(index != reading.current)
    }

    private func menu(at index: Int) -> PracticeMenu {
        PracticeMenu(at: index, of: opening, words: words(practices[index]), act: act, isSideways: true)
    }

    // MARK: - The foot

    private var footRoom: CGFloat { reading.isEnded ? 0 : footHeight }

    /// How far the pages go on behind the foot. VoiceOver cannot be put on a counter that something lies over, so for
    /// it they end above.
    private var underFoot: CGFloat { voiceOver ? 0 : footRoom }

    /// The words of a long text go out above the foot, which has no ground of its own. iOS's soft edge is not drawn for
    /// a page in a book.
    private var fading: some View {
        VStack(spacing: 0) {
            Color.black.ignoresSafeArea(edges: .top)
            if !reading.isEnded {
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 32)
                Color.clear.frame(height: underFoot)
            }
        }
        .ignoresSafeArea(edges: reading.isEnded ? .bottom : [])
    }

    private var foot: some View {
        HStack(spacing: 12) {
            ring.zIndex(1)
            // The last one has none: its room stays, between the ring and the ⋯.
            HStack { next }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            menu
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }

    private var ring: some View {
        let current = reading.current
        return CountLine(
            practice: practices[current], progress: opening.progress(at: current), saysIt: false,
            hold: RingHold(count: { act(.touch, current) }, complete: { act(.finish, current) })
        )
        .contentShape(.circle)
        .onTapGesture { act(.touch, current) }
        .modifier(spoken.counter(at: current, words(practices[current])))
    }

    @ViewBuilder private var next: some View {
        let next = reading.current + 1
        if next < practices.count {
            let name = shown.of(words(practices[next])).name(in: locale).text
            FadingLine(fade: 28) { Text("Next: \(name)").lineLimit(1) }
                .font(.subheadline)
                .foregroundStyle(.readingTextSmall)
        }
    }

    private var menu: some View {
        let menu = menu(at: reading.current)
        return Menu {
            ControlGroup { menu.moves }
            Section { items }
            Section {
                menu.about
                menu.shared
            }
            menu.settings
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: menuWidth * 0.42, weight: .semibold))
                .frame(width: menuWidth, height: menuWidth)
                .contentShape(.circle)
        }
        .menuOrder(.fixed)
        .buttonStyle(.plain)
        .foregroundColor(nil)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("More")
    }
}
