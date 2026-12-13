import SwiftUI
import WirdDomain

/// A Program with no set time, kept at hand: its name alone.
struct ProgramChip: View {
    let program: Program

    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                name.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                TwoLines { name }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(minHeight: 56, maxHeight: .infinity)
        .onPicture(pictures.picture(of: program).chip, corner: Corner.chip)
    }

    private var name: some View {
        ProgramName(program: program)
            .font(.headline)
            .multilineTextAlignment(.leading)
    }
}

/// Keeps a name whole: on one line where it is short, else on two.
private struct TwoLines: Layout {
    private static let oneLine: CGFloat = 176

    func sizeThatFits(proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        guard let name = subviews.first else { return .zero }
        let whole = name.sizeThatFits(.unspecified)
        return stride(from: Self.oneLine, to: whole.width, by: 16).lazy
            .map { CGSize(width: $0, height: name.sizeThatFits(ProposedViewSize(width: $0, height: nil)).height) }
            .first { $0.height < whole.height * 2.5 } ?? whole
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}
