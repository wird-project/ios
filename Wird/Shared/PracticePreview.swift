import SwiftUI
import WirdDomain
import WirdUI

/// A Practice's text lifted from its row, cut where the preview ends.
struct PracticePreview: View {
    /// «Qur’an», «Dhikr».
    let kind: String
    let words: PracticeWords

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: kind)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            if let main = words.main {
                PracticeLine(line: words.lines[main], isQuran: words.origin == .quran, size: .preview)
            }
            if let source = words.source(in: locale) {
                Text(verbatim: source)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(EdgeInsets(top: 18, leading: 20, bottom: 18, trailing: 20))
        .frame(width: 370, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxHeight: 330, alignment: .top)
        .mask {
            GeometryReader { space in
                LinearGradient(
                    stops: [
                        .init(color: .black, location: space.size.height < 330 ? 1 : 0.78),
                        .init(color: .clear, location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
            }
        }
        .background(Color(.systemBackground))
    }
}
