import SwiftUI
import WirdDomain
import WirdUI

/// The Program's name over how far the sitting has come.
struct ReadingTitle: View {
    let opening: ReadingOpening
    let current: Int
    /// Whether the count's own line is off the screen: it then stands here in place of the place.
    let showsCount: Bool
    /// Scroll's list says it at its top.
    let showsName: Bool

    @Environment(\.locale) private var locale

    private var program: Program { opening.program }
    private var hasSeveral: Bool { opening.practices.count > 1 }
    private var place: Text? { hasSeveral ? opening.place(of: current, in: locale) : nil }

    private var detail: Text? {
        showsCount
            ? opening.practices[current].tally(of: opening.progress(at: current), in: locale) ?? place
            : place
    }

    var body: some View {
        VStack(spacing: 4) {
            if showsName {
                FadingLine(fade: 28) { name }
                    .environment(\.layoutDirection, program.name(in: locale).direction)
            }
            if hasSeveral {
                ProgressLine(fraction: opening.sitting.fraction(over: opening.practices))
                    .accessibilityElement()
                    .accessibilityLabel(opening.spokenRest(in: locale))
            }
            detail?
                .font(.caption)
                .foregroundStyle(.readingTextSmall)
                .monospacedDigit()
                .accessibilityHidden(true)
        }
        .accessibilityShowsLargeContentViewer {
            ProgramName(program: program)
        }
    }

    private var name: some View {
        ProgramName(program: program)
            .font(hasSeveral ? .subheadline.weight(.semibold) : .headline)
            .accessibilityValue(place ?? Text(verbatim: ""))
            .accessibilityAddTraits(.isHeader)
    }
}
