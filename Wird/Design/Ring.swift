import SwiftUI

/// How much is said: a ring that fills clockwise in both languages, and once it has closed, a filled tick over it.
struct Ring: View {
    let share: Double
    let done: Text
    let doneStyle: HierarchicalShapeStyle
    let number: String?
    /// How the arc moves; while the ring is held, linear and in the accent.
    let motion: Animation?
    let arc: Color?

    @Environment(\.locale) private var locale
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric private var width: CGFloat

    init(
        _ share: Double, done: Text, doneStyle: HierarchicalShapeStyle = .primary, number: String? = nil,
        width: CGFloat,
        motion: Animation? = nil, arc: Color? = nil
    ) {
        self.share = share
        self.done = done
        self.doneStyle = doneStyle
        self.number = number
        self.motion = motion
        self.arc = arc
        _width = ScaledMetric(wrappedValue: width, relativeTo: .largeTitle)
    }

    private var isDone: Bool { share >= 1 }

    var body: some View {
        ZStack {
            circles
                .animation(motion ?? (reduceMotion ? nil : .progress), value: share)
                .animation(reduceMotion ? nil : .smooth(duration: 0.2), value: number)
                .opacity(isDone ? 0 : 1)
            Image(systemName: "checkmark.circle.fill")
                .resizable()
                .foregroundStyle(doneStyle)
                .scaleEffect(isDone ? 1 : 0.6)
                .opacity(isDone ? 1 : 0)
        }
        .animation(reduceMotion ? nil : .progress.delay(isDone ? 0.1 : 0), value: isDone)
        .frame(width: width, height: width)
        .accessibilityElement()
        .accessibilityLabel(
            isDone ? done : Text("\(Numerals.string(min(99, Int((share * 100).rounded())), in: locale)) percent")
        )
        .accessibilityHidden(share <= 0)
    }

    private var circles: some View {
        let band = width / 10
        return ZStack {
            if contrast == .increased {
                Circle().strokeBorder(.primary, lineWidth: 1)
            } else {
                Circle().strokeBorder(.primary.opacity(0.25), lineWidth: band)
            }
            Circle()
                .inset(by: band / 2)
                .trim(from: 0, to: share)
                .stroke(
                    arc.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary),
                    style: StrokeStyle(lineWidth: band, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .environment(\.layoutDirection, .leftToRight)
                .opacity(share > 0 ? 1 : 0)
            if let number {
                Text(verbatim: number)
                    .font(.system(size: width * 0.5, weight: .bold))
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, band * 1.5)
                    .opacity(isDone ? 0 : 1)
            }
        }
    }
}

extension Animation {
    /// How a ring or a line of progress goes to its new place.
    static let progress = Animation.smooth(duration: 0.35)
}

#Preview {
    let done = Text(verbatim: "Said")
    HStack {
        Ring(0, done: done, width: 20)
        Ring(0.4, done: done, width: 22)
        Ring(1, done: done, width: 28)
        Ring(0.14, done: done, number: "14", width: 34)
        Ring(0.9, done: done, number: "100", width: 34)
    }
}
