import SwiftUI

/// The open cards in the day's order, opened on one of them with the one before it showing at the edge.
struct NowShelf<Cards: View>: View {
    let opensOn: Int
    @ViewBuilder let cards: Cards

    @State private var width: CGFloat = 0
    @State private var position = ScrollPosition(edge: .leading)

    private let margin: CGFloat = 16
    private let gap: CGFloat = 10
    private let behind: CGFloat = 44

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: gap) { cards }
        }
        .contentMargins(.leading, margin, for: .scrollContent)
        .contentMargins(
            .trailing, opensOn == 0 ? margin : max(margin, width - behind - gap - LargeCard.width), for: .scrollContent
        )
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .scrollPosition($position)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
        .onChange(of: [CGFloat(opensOn), width], initial: true) {
            guard width > 0, opensOn > 0 else { return position.scrollTo(edge: .leading) }
            position.scrollTo(x: margin + CGFloat(opensOn) * (LargeCard.width + gap) - gap - behind)
        }
    }
}

/// The Programs with no set time, side by side, or one under another at the largest text sizes.
struct AtHandShelf<Chips: View>: View {
    @ViewBuilder let chips: Chips

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(spacing: 8) { chips }.padding(.horizontal, 16)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) { chips }.fixedSize(horizontal: false, vertical: true)
                }
                .contentMargins(.horizontal, 16, for: .scrollContent)
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
            }
        }
        .spokenHeading("At hand")
    }
}
