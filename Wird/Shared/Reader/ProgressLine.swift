import SwiftUI

/// How far a reading has come, under its name in the bar.
struct ProgressLine: View {
    let fraction: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Capsule()
            .fill(.primary.opacity(0.25))
            .overlay(alignment: .leading) {
                Capsule().fill(.primary).frame(width: 96 * fraction)
            }
            .frame(width: 96, height: 4)
            .clipShape(.capsule)
            .animation(reduceMotion ? nil : .progress, value: fraction)
    }
}

#if DEBUG
    #Preview("A third", traits: .english) {
        ProgressLine(fraction: 1 / 3).padding()
    }
#endif
