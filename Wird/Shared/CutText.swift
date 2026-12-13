import SwiftUI
import UIKit

/// A description cut at two lines, four at the larger sizes, its last line fading under «more», which opens it whole
/// in place.
struct CutText: View {
    let text: String

    @Environment(\.dynamicTypeSize) private var textSize
    @State private var isWhole = false
    @State private var isCut = false

    var body: some View {
        let lines = textSize > .large ? 4 : 2
        Text(verbatim: text)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineLimit(isWhole ? nil : lines)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { measure(lines) }
            .mask { isWhole || !isCut ? AnyView(Color.black) : AnyView(fade) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text))
            .overlay(alignment: .bottomTrailing) {
                if isCut, !isWhole {
                    Button("description.more") { withAnimation { isWhole = true } }
                        .font(.subheadline)
                        .buttonStyle(.borderless)
                }
            }
    }

    private var fade: some View {
        GeometryReader { box in
            let line = box.size.height / CGFloat(textSize > .large ? 4 : 2)
            VStack(spacing: 0) {
                Color.black
                HStack(spacing: 0) {
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 96)
                    Color.clear.frame(width: 44)
                }
                .frame(height: line)
            }
        }
    }

    private func measure(_ lines: Int) -> some View {
        Text(verbatim: text)
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { whole in
                isCut = whole > UIFont.preferredFont(forTextStyle: .subheadline).lineHeight * CGFloat(lines) + 1
            }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        CutText(text: String(repeating: "A long text that runs out of its lines. ", count: 12)).padding()
    }
#endif
