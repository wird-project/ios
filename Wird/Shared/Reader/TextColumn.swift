import SwiftUI

/// Scroll's texts, one under the other. Where it rests is told only once it stops, so a fling works nothing out again
/// on the way.
struct TextColumn<Move: Equatable, Row: View>: View {
    let ids: [Int]
    let current: Int
    /// The column goes to `current` each time this is another one.
    let move: Move
    /// What stays free under the last text, for the end box.
    let foot: CGFloat
    var motion: Animation?
    /// The text at the top where it came to rest.
    let settled: (Int) -> Void
    @ViewBuilder let row: (Int) -> Row

    @State private var top: Int?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(ids, id: \.self) { row($0) }
            }
            .scrollTargetLayout()
            .padding(.bottom, foot)
        }
        .scrollPosition(id: $top, anchor: .top)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .onScrollPhaseChange { _, phase in
            if phase == .idle, let top, top != current {
                settled(top)
            }
        }
        .onChange(of: move) {
            guard top != current else { return }
            if let motion {
                withAnimation(motion) { top = current }
            } else {
                Task { await place() }
            }
        }
        .task { await place() }
    }

    /// Twice: iOS places a text by heights it guesses for those before it, which have their own the second time. It
    /// places one anew only where it had none.
    private func place() async {
        top = current
        try? await Task.sleep(for: .milliseconds(50))
        top = nil
        try? await Task.sleep(for: .milliseconds(20))
        top = current
    }
}

/// Between two texts of Scroll.
struct TextDivider: View {
    var body: some View {
        Divider().padding(.horizontal, 24)
    }
}

#if DEBUG
    #Preview("Ten texts", traits: .english) {
        TextColumn(ids: Array(1 ... 10), current: 1, move: 0, foot: 0, settled: { _ in }, row: { number in
            Text(verbatim: "Text \(number)").frame(height: 200)
        })
    }
#endif
