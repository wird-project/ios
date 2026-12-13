import SwiftUI
import WirdDomain

/// Words in a list, one text set once at the size they are said in: before and after they are only drawn smaller and
/// cut at three lines, so no line ever breaks anew. `foot` comes out under them as they open.
struct UnfoldingWords<Foot: View>: View {
    let words: PracticeWords
    /// How many places it stands after the one being said; below 0 it is past.
    let distance: Int
    /// Whether it is taller than the screen and was just moved on from.
    let leavesUp: Bool
    @ViewBuilder let foot: Foot

    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(Drag.self) private var drag
    @ScaledMetric(relativeTo: .title) private var scaledSpacing: CGFloat = 12
    /// The line VoiceOver is at.
    @AccessibilityFocusState private var heard: Int?

    private var isSaid: Bool { distance == 0 }

    var body: some View {
        Leaving(isSaid: isSaid) {
            unfolding(openness: isSaid && leavesUp ? 0 : openness)
                .opacity(isSaid && leavesUp ? 0 : 1)
            if leavesUp {
                unfolding(openness: 1)
                    .opacity(isSaid ? 1 : 0)
                    .accessibilityHidden(true)
            }
        }
        .preference(key: HeardEnd.self, value: heard.flatMap(isEnd))
    }

    /// Whether a line is the last, or the first, or neither.
    private func isEnd(_ line: Int) -> Bool? {
        line == words.lines.indices.last ? true : line == 0 ? false : nil
    }

    /// Between the Arabic, its translation and the transliteration.
    private var spacing: CGFloat { min(20, scaledSpacing) }

    private func unfolding(openness: CGFloat) -> some View {
        let main = words.main ?? 0
        let others = words.lines.indices.dropFirst(main + 1)
        return Unfolding(
            openness: openness, over: spacing, under: others.isEmpty ? Unfolding.spacing : spacing
        ) {
            VStack(alignment: .leading, spacing: spacing) {
                words.basmalahLine.accessibilityHidden(!isSaid)
                ForEach(0 ..< main, id: \.self) {
                    line($0, .second)
                        .accessibilityFocused($heard, equals: $0)
                        .accessibilityHidden(!isSaid)
                }
            }
            .allowsHitTesting(false)
            .foregroundStyle(.primary)
            .modifier(Emerging(openness: openness, from: isRightToLeft ? .bottomLeading : .bottomTrailing))
            .opacity(strength)
            .geometryGroup()

            mainWords(openness: openness)
                .allowsHitTesting(false)
                .foregroundStyle(.primary)
                .opacity(mainStrength)
                .accessibilityHidden(!isSaid)
                .blur(radius: blur)
                .geometryGroup()

            VStack(alignment: .leading, spacing: Unfolding.spacing) {
                ForEach(others, id: \.self) { line($0, .largest).accessibilityFocused($heard, equals: $0) }
                    .allowsHitTesting(false)
                foot
            }
            .foregroundStyle(.primary)
            .modifier(Emerging(openness: openness, from: .topLeading))
            .opacity(strength)
            .accessibilityHidden(!isSaid)
            .geometryGroup()

            GeometryReader { proxy in
                Color.clear.preference(key: OpenHeight.self, value: proxy.size)
            }
        }
    }

    /// The main line, cut at three lines while it is folded.
    private func mainWords(openness: CGFloat) -> some View {
        VStack {
            if let main = words.main {
                let line = line(main, .largest)
                Capped {
                    line.lineLimit(3).hidden()
                    line.fixedSize(horizontal: false, vertical: true)
                        .accessibilityFocused($heard, equals: main)
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.8))
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                .clipShape(CutAtTheFoot(bleed: Unfolding.spacing * openness))
                .scaleEffect(
                    Unfolding.scale(at: openness),
                    anchor: line.isRightToLeft == isRightToLeft ? .topLeading : .topTrailing
                )
            }
        }
    }

    private var isRightToLeft: Bool { layoutDirection == .rightToLeft }

    private func line(_ index: Int, _ size: PracticeLine.Size) -> PracticeLine {
        PracticeLine(line: words.lines[index], isQuran: words.origin == .quran, size: size)
    }

    /// From 0, as it is seen before and after, to 1, as it is said.
    private var openness: CGFloat {
        switch distance {
        case 0: 1
        case 1: max(0, drag.share)
        case -1: max(0, -drag.share)
        default: 0
        }
    }

    /// How near a drag is to making it the one said.
    private var light: CGFloat {
        switch distance {
        case 1: max(0, drag.pull)
        case -1: max(0, -drag.pull)
        default: 0
        }
    }

    /// The one being said dims as a drag takes it away.
    private var strength: CGFloat {
        isSaid ? 1 - 0.75 * abs(drag.pull) : 1
    }

    private var mainStrength: Double {
        if isSaid {
            return strength
        }
        let dim: Double = if contrast == .increased {
            0.6
        } else {
            distance < 0 ? .practicePast : .practiceNext
        }
        return dim + (1 - dim) * light
    }

    private var blur: CGFloat {
        guard contrast != .increased, !reduceTransparency else { return 0 }
        let steps = min(3, distance < 0 ? -distance : max(0, distance - 1))
        return CGFloat(steps) * 1.3 * (reduceMotion ? 1 : 1 - light)
    }
}

/// The main words with what stands above and below them. Folded, only the main words are left, smaller. Every place is
/// in step with `openness`.
private struct Unfolding: Layout {
    var openness: CGFloat
    let over: CGFloat
    let under: CGFloat

    static let spacing: CGFloat = 8

    var animatableData: CGFloat {
        get { openness }
        set { openness = newValue }
    }

    static func scale(at openness: CGFloat) -> CGFloat {
        0.8 + 0.2 * openness
    }

    private struct Parts {
        let above, capped, whole, below: CGFloat

        var folded: CGFloat { capped }
        var open: CGFloat { above + whole + below }
    }

    private func parts(of subviews: Subviews, in width: CGFloat?) -> Parts {
        func height(_ index: Int, _ height: CGFloat? = nil) -> CGFloat {
            subviews[index].sizeThatFits(ProposedViewSize(width: width, height: height)).height
        }
        func spaced(_ height: CGFloat, _ spacing: CGFloat) -> CGFloat {
            height > 0 ? height + spacing : 0
        }
        return Parts(
            above: spaced(height(0), over), capped: height(1, 0) * Self.scale(at: 0), whole: height(1, .infinity),
            below: spaced(height(2), under)
        )
    }

    private func between(_ folded: CGFloat, _ open: CGFloat) -> CGFloat {
        folded + (open - folded) * openness
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let parts = parts(of: subviews, in: proposal.width)
        return CGSize(
            width: proposal.replacingUnspecifiedDimensions().width, height: between(parts.folded, parts.open)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let parts = parts(of: subviews, in: bounds.width)
        let main = bounds.minY + between(0, parts.above)
        let height = between(parts.capped, parts.whole)
        func place(_ index: Int, _ top: CGFloat, _ height: CGFloat? = nil) {
            subviews[index].place(
                at: CGPoint(x: bounds.minX, y: top), proposal: ProposedViewSize(width: bounds.width, height: height)
            )
        }
        place(0, main - parts.above)
        place(1, main, height / Self.scale(at: openness))
        place(2, main + height + under)
        place(3, bounds.minY, parts.open)
    }
}

/// What stands around the main words comes out of them: it grows away from their edge as it fades in, and only once
/// there is some room for it.
@Animatable private struct Emerging: ViewModifier {
    var openness: CGFloat
    @AnimatableIgnored let from: UnitPoint

    func body(content: Content) -> some View {
        let share = max(0, (openness - 0.2) / 0.8)
        content
            .scaleEffect(0.7 + 0.3 * share, anchor: from)
            .opacity(share)
    }
}

/// A text as tall as it is asked to be, from the lines its first subview is limited to up to its whole height. Between
/// the two its third subview takes away its foot, so no line is seen cut through.
private struct Capped: Layout {
    static let fade: CGFloat = 48

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = ProposedViewSize(width: proposal.width, height: nil)
        let capped = subviews[0].sizeThatFits(width)
        let whole = subviews[1].sizeThatFits(width)
        return CGSize(
            width: whole.width,
            height: min(max(proposal.height ?? whole.height, capped.height), whole.height)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let width = ProposedViewSize(width: bounds.width, height: nil)
        let capped = subviews[0].sizeThatFits(width).height
        let whole = subviews[1].sizeThatFits(width).height
        let fade = max(0, min(Self.fade, bounds.height - capped, whole - bounds.height))
        subviews[0].place(at: bounds.origin, proposal: width)
        subviews[1].place(at: bounds.origin, proposal: width)
        subviews[2].place(
            at: CGPoint(x: bounds.minX, y: bounds.maxY - fade),
            proposal: ProposedViewSize(width: bounds.width, height: fade / 0.8)
        )
    }
}

/// Cuts nothing but the foot, so marks that reach out of their line stay whole.
private nonisolated struct CutAtTheFoot: Shape {
    var bleed: CGFloat

    var animatableData: CGFloat {
        get { bleed }
        set { bleed = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let side = ReadingLine.gap
        return Path(CGRect(
            x: rect.minX - side, y: rect.minY - side, width: rect.width + 2 * side, height: rect.height + side + bleed
        ))
    }
}

/// A Practice taller than the screen is left from its end, while its first lines are what stays of it above. So a copy
/// goes up by its foot and fades, and the words come in with it.
private struct Leaving: Layout {
    let isSaid: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        (isSaid ? subviews.last : subviews.first)?.sizeThatFits(proposal) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let width = ProposedViewSize(width: bounds.width, height: nil)
        for subview in subviews {
            let height = subview.sizeThatFits(width).height
            let foot = subviews.count > 1 ? bounds.height - height : 0
            subview.place(at: CGPoint(x: bounds.minX, y: bounds.minY + foot), proposal: width)
        }
    }
}
