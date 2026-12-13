import SwiftUI
import WirdDomain

struct ReadingList<Row: View, Held: View, Lifted: View>: View {
    let count: Int
    let current: Int
    let line: ReadingLine
    /// Whether a drag past the last Practice does something.
    let hasEnd: Bool
    /// Whether VoiceOver is brought to a counter under the words, and not to the words themselves.
    let hasCounter: Bool
    let touch: () -> Void
    /// `false` where the screen stays on the one it had.
    let swipe: (Int) -> Bool
    /// Whether a finger drags the list.
    let holds: (Bool) -> Void
    let lineHides: (Bool) -> Void
    let row: (_ index: Int, _ current: Int, _ leavesUp: Bool) -> Row
    /// The menu that a touch and hold anywhere opens, where there is one, and what is lifted over it.
    let held: () -> Held
    let lifted: () -> Lifted

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    @State private var shown: Int
    /// How far down the Practice being said the list is seen: 0 at its start, its travel at its end, beyond either
    /// while a drag pulls. The one value that moves the list; a move to another Practice springs it with the layout, as
    /// one.
    @State private var offset: CGFloat = 0
    @State private var measures = Measures()
    @State private var drag = Drag()
    /// iOS draws its soft edge under the bar only over a list scrolled from its top, and this one is moved by `offset`
    /// instead: it stays scrolled by a point, so the words that go up under the bar blur as on any other screen.
    @State private var scrolled = ScrollPosition()
    private static var underScrolled: CGFloat { 1 }
    /// The Practice taller than the screen that was just moved on from.
    @State private var leftUp: Int?
    /// Set back when the system cancels a drag too, which ends it without `onEnded`.
    @GestureState private var isTouching = false

    private final class Measures {
        /// A layout pass before the list has its width measures rows far taller than they are, and a row is not always
        /// measured again: only what was measured at the widest width counts.
        private var sizes: [Int: CGSize] = [:]
        private var width: CGFloat = 0

        func measured(_ index: Int, _ size: CGSize) {
            sizes[index] = size
            width = max(width, size.width)
        }

        func height(of index: Int) -> CGFloat? {
            sizes[index].flatMap { $0.width == width ? $0.height : nil }
        }

        /// Where a spring has the list at this moment, while `offset` already says where it ends.
        let live = LiveOffset()
        /// Where the finger took hold, and where it has the list, before the list resists it past either end.
        var start: CGFloat = 0
        var finger: CGFloat = 0
        var isDragging = false
    }

    init(
        count: Int,
        current: Int,
        line: ReadingLine,
        hasEnd: Bool,
        hasCounter: Bool,
        touch: @escaping () -> Void,
        swipe: @escaping (Int) -> Bool,
        holds: @escaping (Bool) -> Void,
        lineHides: @escaping (Bool) -> Void,
        @ViewBuilder row: @escaping (_ index: Int, _ current: Int, _ leavesUp: Bool) -> Row,
        @ViewBuilder held: @escaping () -> Held,
        @ViewBuilder lifted: @escaping () -> Lifted
    ) {
        self.count = count
        self.current = current
        self.line = line
        self.hasEnd = hasEnd
        self.hasCounter = hasCounter
        self.touch = touch
        self.swipe = swipe
        self.holds = holds
        self.lineHides = lineHides
        self.row = row
        self.held = held
        self.lifted = lifted
        _shown = State(initialValue: current)
    }

    /// Only those that can be seen are made, as many as the shortest folded fill above and below the one said.
    private var near: Range<Int> { max(0, shown - 6) ..< min(count, shown + 7) }

    var body: some View {
        ScrollView {
            ReadingLayout(current: shown - near.lowerBound, line: line) {
                ForEach(near, id: \.self) { index in
                    row(index, shown, index == leftUp)
                        .onPreferenceChange(OpenHeight.self) { size in
                            measures.measured(index, size)
                            stayOnPractice(at: index)
                        }
                        .onPreferenceChange(HeardEnd.self) { isEnd in follow(index, toEnd: isEnd) }
                }
            }
            .modifier(Offset(offset: offset, live: measures.live))
            .id(reduceMotion ? shown : 0)
            .transition(.opacity)
            .containerRelativeFrame(.vertical)
            .background {
                Button(action: touch) { Color.clear.contentShape(.rect) }
                    .buttonStyle(Still())
                    .contextMenu(menuItems: held, preview: lifted)
                    .disabled(voiceOver)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
            .highPriorityGesture(dragging)
            .padding(.vertical, Self.underScrolled)
        }
        .scrollPosition($scrolled)
        .onAppear { scrolled.scrollTo(y: Self.underScrolled) }
        .scrollDisabled(true)
        .scrollIndicators(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .environment(drag)
        .accessibilityScrollAction { edge in
            let travel = travel()
            let part = line.room * 0.8
            offset = min(max(edge == .bottom ? offset + part : offset - part, 0), travel)
        }
        .onChange(of: offset) { lineHides(travel() - max(0, offset) > line.glimpse) }
        .onChange(of: current, initial: true) {
            if current != shown {
                move(to: current, at: 0)
            }
        }
        .task(id: current) { await showCounter() }
        .onChange(of: isTouching) {
            if !isTouching, measures.isDragging {
                letGo(at: 0, predicted: measures.finger)
            }
        }
        .onChange(of: line) { old, line in
            guard old.room == line.room else {
                offset = 0
                return
            }
            let travel = travel()
            withAnimation(spring(0)) {
                offset = line.glimpse > old.glimpse ? travel : min(offset, travel)
            }
        }
    }

    /// How far a tall Practice scrolls in itself: 0 for one that fits.
    private func travel() -> CGFloat {
        measures.height(of: shown).map(line.travel(for:)) ?? 0
    }

    /// How far the list moves until the Practice before and the one after are open where they are said; 0 where there
    /// is none.
    private func reach() -> Reach {
        guard let height = measures.height(of: shown) else { return Reach() }
        let top = line.top(for: height)
        let travel = line.travel(for: height)
        func way(to index: Int, _ way: (CGFloat) -> CGFloat) -> CGFloat {
            guard (0 ..< count).contains(index) else { return 0 }
            return measures.height(of: index).map { max(1, way($0)) } ?? .infinity
        }
        return Reach(
            back: way(to: shown - 1) { line.top(for: $0) + $0 + ReadingLine.gap - top },
            next: way(to: shown + 1) { top + height + ReadingLine.gap - travel - line.top(for: $0) }
        )
    }

    /// A text made shorter would leave the list where it cannot rest.
    private func stayOnPractice(at index: Int) {
        guard index == shown, !measures.isDragging else { return }
        let travel = travel()
        if offset > travel {
            offset = travel
        }
    }

    /// VoiceOver cannot move on to what is off the screen either: with the last of the words the foot under them comes,
    /// and with the first the beginning is back. Where there is a counter, it goes to the end by itself.
    private func follow(_ index: Int, toEnd isEnd: Bool?) {
        guard let isEnd, index == shown, !hasCounter else { return }
        offset = isEnd ? travel() : 0
    }

    /// VoiceOver cannot be put on a counter that is off the screen, so a tall Practice goes to its end, once the list
    /// has sprung to it.
    private func showCounter() async {
        guard voiceOver, hasCounter else { return }
        try? await Task.sleep(for: .seconds(Self.springs + 0.1))
        guard !Task.isCancelled else { return }
        offset = travel()
    }

    // MARK: - The finger

    private var dragging: some Gesture {
        DragGesture(minimumDistance: 10)
            .updating($isTouching) { _, touching, _ in touching = true }
            .onChanged { value in
                if !measures.isDragging {
                    measures.isDragging = true
                    measures.start = measures.live.value
                    holds(true)
                }
                let travel = travel()
                let reach = reach()
                let finger = measures.start - value.translation.height
                measures.finger = finger
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    offset = line.seen(finger, travel: travel, reach: reach)
                }
                let pull = Swipe.pull(at: finger, travel: travel, reach: reach)
                let share = reduceMotion ? 0 : Swipe.share(of: finger, travel: travel, over: reach)
                if drag.pull != pull {
                    drag.pull = pull
                }
                if drag.share != share {
                    drag.share = share
                }
            }
            .onEnded { value in
                letGo(
                    at: -value.velocity.height / 1000,
                    predicted: measures.start - value.predictedEndTranslation.height
                )
            }
    }

    /// `velocity` in points per millisecond down the list; `predicted` is where the finger's own speed would take it.
    private func letGo(at velocity: CGFloat, predicted: CGFloat) {
        let travel = travel()
        let finger = measures.finger
        var reach = reach()
        if hasEnd, shown == count - 1 {
            reach.next = 2 * Swipe.far
        }
        let step = Swipe.step(from: measures.start, to: finger, velocity: velocity, travel: travel, reach: reach)
        measures.isDragging = false
        let moves = step != 0 && swipe(step)
        holds(false)
        if moves, (0 ..< count).contains(shown + step) {
            move(to: shown + step, at: velocity)
            return
        }
        let rest = min(max(finger < 0 || finger > travel || step != 0 ? finger : predicted, 0), travel)
        withAnimation(spring(abs(velocity) * 1000 / max(abs(offset - rest), 1))) {
            offset = rest
            drag.pull = 0
            drag.share = 0
        }
    }

    /// Moves to a Practice: the list and the layout spring as one from where they are seen, so nothing is put anywhere
    /// first and no frame shows the one without the other.
    private func move(to index: Int, at velocity: CGFloat) {
        let travel = travel()
        let reach = reach()
        let way = index > shown ? reach.next + travel - offset : reach.back + offset
        let speed = way.isFinite ? min(12, abs(velocity) * 1000 / max(way, 40)) : 0
        leftUp = index > shown && travel > 0 ? shown : nil
        withAnimation(reduceMotion ? .default : spring(speed)) {
            shown = index
            offset = 0
            drag.pull = 0
            drag.share = 0
        }
    }

    /// How long, in seconds, the list takes to another Practice.
    private static var springs: Double { 0.5 }

    private func spring(_ speed: CGFloat) -> Animation {
        .interpolatingSpring(duration: Self.springs, bounce: 0, initialVelocity: speed)
    }
}

private final class LiveOffset {
    var value: CGFloat = 0
}

/// The list seen where `offset` has it, which reports where a spring has it at each frame.
@Animatable private struct Offset: ViewModifier {
    var offset: CGFloat
    @AnimatableIgnored let live: LiveOffset

    func body(content: Content) -> some View {
        live.value = offset
        return content.offset(y: -offset)
    }
}

/// The whole screen is pressed, so nothing on it answers the press; a tap gesture would let a long touch go uncounted.
private struct Still: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

private struct ReadingLayout: Layout {
    let current: Int
    let line: ReadingLine

    func sizeThatFits(proposal: ProposedViewSize, subviews _: Subviews, cache _: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 0, height: line.room))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        guard subviews.indices.contains(current) else { return }
        let width = ProposedViewSize(width: bounds.width, height: nil)
        let heights = subviews.map { height(of: $0, in: bounds.width) }
        let top = bounds.minY + line.top(for: heights[current])

        var start = top
        for index in current ..< subviews.count {
            subviews[index].place(at: CGPoint(x: bounds.minX, y: start), proposal: width)
            start += heights[index] + ReadingLine.gap
        }
        start = top
        for index in (0 ..< current).reversed() {
            start -= heights[index] + ReadingLine.gap
            subviews[index].place(at: CGPoint(x: bounds.minX, y: start), proposal: width)
        }
    }

    private func height(of subview: LayoutSubview, in width: CGFloat) -> CGFloat {
        subview.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
    }
}
