import SwiftUI

/// One line that runs out under a fade where it is too long, and never ends in "…". It is cut at the end of the
/// layout's direction, so words in the other script bring their own.
struct FadingLine<Content: View>: View {
    var fade: CGFloat = 96
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            content.fixedSize()
            content.fixedSize()
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, marks)
                .clipped()
                .mask {
                    HStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: fade)
                    }
                }
                .padding(.vertical, -marks)
        }
        .lineLimit(1)
    }

    /// What Arabic marks reach out of their line.
    private var marks: CGFloat { 8 }
}

#if DEBUG
    #Preview("Too long, and short", traits: .english) {
        VStack(alignment: .leading) {
            FadingLine { Text(verbatim: String(repeating: "A line too long for its place. ", count: 4)) }
            FadingLine { Text(verbatim: "A short line") }
        }
        .padding()
    }
#endif
