import SwiftUI

/// The first open's six steps across the top of every screen, filled up to this one.
struct StepLines: View {
    let step: FirstOpenStep
    /// The steps the reader came through: their lines go back to them.
    let earlier: [FirstOpenStep]
    /// The lines answer down to the search field, while there is one under them.
    let isSearching: Bool
    let goBack: (FirstOpenStep) -> Void

    private static let lines: [FirstOpenStep] = [.welcome, .wird, .choose, .lines, .place, .remind]
    private static let margin: CGFloat = 13

    @Environment(\.layoutDirection) private var direction

    private func back() {
        if let last = earlier.last {
            goBack(last)
        }
    }

    /// The line of the step before, so that a touch sent to the whole band goes back one step.
    private var backPoint: UnitPoint {
        let index = earlier.last.flatMap(Self.lines.firstIndex) ?? 0
        let share = (Double(index) + 0.5) / Double(Self.lines.count)
        return UnitPoint(x: direction == .rightToLeft ? 1 - share : share, y: 0.5)
    }

    var body: some View {
        let filled = Self.lines.prefix { !step.comes(before: $0) }.count
        let ink = step == .choose ? Color.primary : .white
        HStack(spacing: 0) {
            ForEach(Self.lines, id: \.self) { line in
                Capsule()
                    .fill(ink.opacity(step.comes(before: line) ? (step == .choose ? 0.45 : 0.5) : 1))
                    .frame(height: 4)
                    .padding(.horizontal, 3)
                    .padding(.top, 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .contentShape(.rect)
                    .onTapGesture {
                        if earlier.contains(line) {
                            goBack(line)
                        }
                    }
            }
        }
        .padding(.horizontal, Self.margin)
        .frame(height: isSearching ? StepTop.height : 44)
        .contentShape(.rect)
        .onTapGesture {}
        .background {
            if !isSearching {
                Button("", action: back)
                    .keyboardShortcut(.cancelAction)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("step \(filled) \(Self.lines.count)"))
        .accessibilityAddTraits(earlier.isEmpty ? [] : .isButton)
        .accessibilityRemoveTraits(earlier.isEmpty ? .isButton : [])
        .accessibilityActivationPoint(backPoint)
        .accessibilityAction(.default, back)
        .accessibilityAction(.escape, back)
    }
}

/// A step's top: no bar, room for the lines, and on a picture a shade behind them while the words scroll under.
struct StepTop: ViewModifier {
    var isOnPicture = true

    static let height: CGFloat = 28

    @State private var isScrolled = false

    func body(content: Content) -> some View {
        content
            .scrollEdgeEffectStyle(.soft, for: [.top, .bottom])
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 1 } action: {
                isScrolled = $1
            }
            .safeAreaBar(edge: .top, spacing: 0) { Color.clear.frame(height: Self.height).accessibilityHidden(true) }
            .overlay {
                if isOnPicture, isScrolled {
                    GeometryReader { page in
                        let top = page.safeAreaInsets.top
                        LinearGradient(stops: [
                            .init(color: .black.opacity(0.8), location: (top + 14) / (top + 50)),
                            .init(color: .clear, location: 1),
                        ], startPoint: .top, endPoint: .bottom)
                            .frame(height: top + 50)
                            .ignoresSafeArea()
                    }
                    .allowsHitTesting(false)
                }
            }
            .background(WaysBack())
            .toolbarVisibility(.hidden, for: .navigationBar)
    }
}

extension EnvironmentValues {
    /// Where VoiceOver goes after a change of step: never to the lines.
    @Entry var stepFocus: AccessibilityFocusState<FirstOpenStep?>.Binding?
}

/// The first thing VoiceOver reads on a step.
struct StepFocus: ViewModifier {
    let step: FirstOpenStep
    @Environment(\.stepFocus) private var focus

    func body(content: Content) -> some View {
        if let focus {
            content.accessibilityFocused(focus, equals: step)
        } else {
            content
        }
    }
}

extension View {
    func stepTitle(_ step: FirstOpenStep) -> some View {
        font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
            .modifier(StepFocus(step: step))
    }
}

/// iOS turns the swipes back off with the bar it hides, and the two-finger scrub with them.
struct WaysBack: UIViewControllerRepresentable {
    func makeUIViewController(context _: Context) -> Holder {
        Holder()
    }

    func updateUIViewController(_: Holder, context _: Context) {}

    final class Holder: UIViewController, UIGestureRecognizerDelegate {
        override func viewIsAppearing(_ animated: Bool) {
            super.viewIsAppearing(animated)
            guard let pages = navigationController else { return }
            for swipe in [pages.interactivePopGestureRecognizer, pages.interactiveContentPopGestureRecognizer] {
                swipe?.delegate = self
                swipe?.isEnabled = true
            }
            pages.view.accessibilityPerformEscapeBlock = { [weak pages] in
                pages?.popViewController(animated: true) != nil
            }
        }

        func gestureRecognizerShouldBegin(_: UIGestureRecognizer) -> Bool {
            (navigationController?.viewControllers.count ?? 0) > 1
        }
    }
}
