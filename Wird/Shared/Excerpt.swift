import SwiftUI

/// Words cut to a number of lines, the last running out under a fade: never «…».
struct Excerpt: View {
    let words: Text
    let lines: Int
    var fade: CGFloat = 96

    @State private var shown: CGFloat = 0
    @State private var whole: CGFloat = 0

    var body: some View {
        words
            .lineLimit(lines)
            .hidden()
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { shown = $0 }
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .topLeading) {
                words
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { whole = $0 }
            }
            .clipped()
            .mask {
                VStack(spacing: 0) {
                    Color.black
                    if whole > shown + 1 {
                        HStack(spacing: 0) {
                            Color.black
                            LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                                .frame(width: fade)
                        }
                        .frame(height: shown / CGFloat(lines))
                    }
                }
            }
            .font(.body)
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        Excerpt(words: Text(verbatim: String(repeating: "Words that run out. ", count: 12)), lines: 2).padding()
    }
#endif
