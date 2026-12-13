import SwiftUI
import WirdDomain
import WirdUI

/// The ring under the words being said, and what it means in words.
struct CountLine: View {
    let practice: Practice
    let progress: PracticeProgress
    /// Page's foot has the ring alone, on a glass circle of its own.
    var saysIt = true
    /// What a touch on the ring and a hold of it do, where they may.
    var hold: RingHold?

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(SettingKey.vibration) private var vibration = Vibration.medium
    @State private var press = Press.none
    /// Set back by the system when the hold ends, or when a swipe of the list takes the touch.
    @GestureState private var finger = Press.none
    /// The arc while the ring is held.
    @State private var fill: Double?
    @State private var waiting: Task<Void, Never>?

    /// Whether the touch under way was held: a hold let go of before the ring is full records nothing.
    @State private var wasHeld = false

    private enum Press {
        case none, down, held, left
    }

    var body: some View {
        HStack(spacing: 8) {
            Ring(
                fill ?? ringShare, done: Text("Complete"), doneStyle: .secondary, number: ringNumber, width: 34,
                motion: fill == nil ? nil : .linear(duration: fillsIn),
                arc: fill == nil ? nil : .accentColor
            )
            .background {
                Circle().fill(.ultraThinMaterial).opacity(press == .held && saysIt ? 1 : 0)
            }
            .glassEffect(saysIt ? .identity : .regular.interactive(), in: .circle)
            .scaleEffect(press == .held ? Self.grown : 1)
            .offset(x: press == .held ? inward : 0)
            .contentShape(.circle.inset(by: saysIt ? -5 : 0))
            .onTapGesture {
                if holds, !wasHeld {
                    hold?.count()
                }
            }
            .gesture(holding)
            .allowsHitTesting(holds)
            .onChange(of: holds) { _, holds in
                press = holds ? .none : .left
            }
            .onChange(of: finger) { _, finger in
                switch finger {
                case .down: wasHeld = false
                case .held where press == .none:
                    wasHeld = true
                    grow()
                case .held: break
                case .left: letGo()
                case .none:
                    letGo()
                    if holds {
                        press = .none
                    }
                }
            }
            .onChange(of: progress) { fill = nil }
            .sensoryFeedback(trigger: press) { _, press in press == .held ? vibration.impact(.solid, 0.5) : nil }
            .zIndex(1)
            if saysIt {
                words
                    .font(.subheadline)
                    .foregroundStyle(.readingTextSmall)
                    .contentTransition(.opacity)
                    .opacity(press == .held ? 0 : 1)
                    .allowsHitTesting(false)
            }
        }
        .animation(reduceMotion ? nil : .progress, value: progress)
        .frame(maxWidth: saysIt ? .infinity : nil, alignment: .leading)
    }

    /// A touch held this long, in seconds, is no count any more.
    private static let holdsAfter = 0.3
    /// How long, in seconds, an empty ring takes to fill while it is held: time enough to let go of it.
    private static let fills = 1.5
    /// What is left of it.
    private var fillsIn: Double { Self.fills * (1 - ringShare) }

    /// How much a held ring grows, centred on itself.
    private static let grown: CGFloat = 88 / 34

    /// A held ring is moved in from the screen's edge, which stands 16 from it, just as far as keeps it whole.
    private var inward: CGFloat {
        let radius: CGFloat = 17
        return max(0, radius * Self.grown - (16 + radius))
    }

    /// A ring with a check is a touch only.
    private var holds: Bool {
        hold != nil && practice.counting != .once && !progress.isCompleted
    }

    /// A touch let go at once counts; held, the ring grows over the text and fills, and is the count reached when full.
    /// Let go before, or leaving the ring, nothing is recorded.
    private var holding: some Gesture {
        LongPressGesture(minimumDuration: Self.holdsAfter, maximumDistance: Self.leaves)
            .sequenced(before: DragGesture(minimumDistance: 0))
            .updating($finger) { value, finger, _ in
                if case .first(true) = value {
                    finger = .down
                }
                guard case let .second(true, drag) = value, finger != .left else { return }
                let isOff = drag.map { hypot($0.translation.width, $0.translation.height) > Self.leaves } ?? false
                finger = isOff ? .left : .held
            }
    }

    /// How far a finger goes from the ring before it has left it.
    private static let leaves: CGFloat = 22

    private func grow() {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.15)) { press = .held }
        fill = ringShare
        waiting = Task {
            // Just short of full: the tick is the completion's, not the fill's.
            fill = 1.0.nextDown
            try? await Task.sleep(for: .seconds(fillsIn))
            guard press == .held, holds, !Task.isCancelled else { return }
            hold?.complete()
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.2)) { press = .left }
        }
    }

    private func letGo() {
        waiting?.cancel()
        guard press != .none else { return }
        if press == .held {
            withAnimation(.smooth(duration: 0.2)) {
                press = .left
                fill = nil
            }
        } else {
            press = .left
        }
    }

    private var isKept: Bool { practice.counting == .unending && progress.count > 0 }

    private var ringShare: Double { isKept ? 0 : practice.fraction(of: progress) }

    private var ringNumber: String? {
        practice.counting == .once ? nil : progress.count.written(in: locale)
    }

    private var words: Text? {
        switch practice.counting {
        case .once:
            return progress.isCompleted ? nil : Text("Tap to complete")
        case .unending:
            return progress == .unbegun ? Text("Tap to count") : nil
        case let .upTo(total), let .past(total):
            guard progress.isCompleted else { return Text("of \(total.written(in: locale))") }
            return progress.count > total
                ? Text("Count reached **+\((progress.count - total).written(in: locale))**")
                : Text("Count reached")
        }
    }
}

/// A touch on the ring counts, a hold of it completes the Practice.
struct RingHold {
    let count: () -> Void
    let complete: () -> Void
}

extension Practice {
    /// How far its count came, in one short line: «33 of 33». `nil` where there is nothing to say.
    func tally(of progress: PracticeProgress, in locale: Locale) -> Text? {
        switch counting {
        case .once:
            return nil
        case .unending:
            return progress.count > 0 ? Text(verbatim: progress.count.written(in: locale)) : nil
        case let .upTo(total), let .past(total):
            let count = (progress.isCompleted ? total : min(total, progress.count)).written(in: locale)
            let number = total.written(in: locale)
            if progress.count > total {
                return Text("\(count) of \(number) · +\((progress.count - total).written(in: locale))")
            }
            return progress.isCompleted || progress.count > 0 ? Text("\(count) of \(number)") : nil
        }
    }
}
