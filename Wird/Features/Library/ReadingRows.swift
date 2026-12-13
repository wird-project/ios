import SwiftUI
import WirdDomain

/// The shares of a reading still to read, the next one first, each with its bounds. A later one opens to look ahead.
struct ReadingRows: View {
    let shares: [ArraySlice<SharedRange.Ayah>]
    let words: ShareWords
    let open: (ArraySlice<SharedRange.Ayah>) -> Void

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(shares.enumerated()), id: \.element.startIndex) { index, share in
                let line = words.line(of: share, isNext: index == 0)
                Button { open(share) } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: words.title(of: share))
                                .font(.body)
                            if let line {
                                Text.detail(line, isLarge: false)
                                    .font(.subheadline)
                                    .foregroundStyle(.readableSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 12)
                        .padding(.trailing, 16)
                        Divider()
                    }
                    .padding(.leading, 16)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// What is left to read of a Program read in shares.
struct SharesLeft {
    let shares: [ArraySlice<SharedRange.Ayah>]
    let words: ShareWords
    let isBegun: Bool
    /// What the next share is called. Once nothing is left it is the first again.
    let next: String?

    /// `nil` for a Program that is not read in shares.
    init?(_ program: Program, of range: SharedRange, after kept: Sitting?, in corpus: Corpus, locale: Locale) {
        guard let reading = program.sharedPractice, let unit = reading.share?.unit else { return nil }
        let place = kept?[reading.id].place
        shares = range.shares(after: place)
        words = ShareWords(range, by: unit, in: corpus, locale: locale)
        isBegun = place != nil
        next = (shares.first ?? range.shares(after: nil).first).map(words.title)
    }
}
