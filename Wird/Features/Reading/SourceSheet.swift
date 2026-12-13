import SwiftUI
import WirdDomain
import WirdUI

/// Where a Practice's words come from, each hadith whole and nothing added to it.
struct SourceSheet: View {
    let practice: Practice
    let words: PracticeWords

    @Environment(\.dismiss) private var dismiss
    @State private var namesCollection = false

    var body: some View {
        NavigationStack {
            ScrollView {
                SourceList(practice: practice, words: words, isTitled: false, names: $namesCollection)
                    .padding(16)
            }
            .navigationTitle("Source")
            .navigationSubtitle(namesCollection ? Text("Ḥiṣn al-Muslim") : Text(verbatim: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }
}

/// Where a text comes from, read as it comes on the screen. On a page of its own it stands under its heading; in the
/// sheet the bar holds it.
struct SourceList: View {
    let practice: Practice
    let words: PracticeWords
    let isTitled: Bool
    /// Set once it is known whether the Collection is named over it.
    var names = Binding.constant(false)

    @Environment(Corpus.self) private var corpus
    @State private var source: PracticeSource?
    @State private var didNotOpen = false

    var body: some View {
        ZStack {
            if let source {
                SourceText(source: source, words: words, isTitled: isTitled)
            } else if didNotOpen {
                UnreadText(tryAgain: read)
            }
        }
        .onAppear(perform: read)
    }

    private func read() {
        source = corpus.source(of: practice)
        didNotOpen = source == nil
        names.wrappedValue = source?.namesCollection(for: words) == true
    }
}

/// The hadith a Practice's words come from, and the works its Collection names.
private struct SourceText: View {
    let source: PracticeSource
    let words: PracticeWords
    let isTitled: Bool

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if isTitled {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Source").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    if source.namesCollection(for: words) {
                        Text("Ḥiṣn al-Muslim").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            if words.origin == .quran {
                quran
            }
            ForEach(source.hadith) { hadith in
                if words.origin == .quran || hadith != source.hadith.first {
                    Divider()
                }
                entry(hadith)
            }
            if !source.citations.isEmpty {
                works(source)
            }
            if source == .none, words.origin == .dhikr {
                Text("No source is named in Ḥiṣn al-Muslim for this text.")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var quran: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let label = words.reference {
                VStack(alignment: .leading, spacing: 2) {
                    heading(Text(verbatim: label.name(in: locale)))
                    if case let .surahRange(from, through) = label.reference {
                        Text("Sūrahs \(Numerals.string(from, in: locale)) to \(Numerals.string(through, in: locale))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Text("Madinah muṣḥaf, 1421 AH print")
            if corpus.language == .english {
                Text("Translation: Saheeh International")
            }
        }
    }

    private func entry(_ hadith: HadithText) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                heading(Text(verbatim: hadith.title(in: locale)))
                if let reference = hadith.collectionReference {
                    Text(verbatim: reference).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Text(marked(hadith))
                .font(.title3)
                .lineHeight(.multiple(factor: 1.6))
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private func works(_ source: PracticeSource) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if !source.hadith.isEmpty {
                Divider().padding(.bottom, 16)
            }
            VStack(alignment: .leading, spacing: 2) {
                heading(
                    source.hadith.isEmpty
                        ? Text("Sources named in Ḥiṣn al-Muslim")
                        : Text("Other sources named in Ḥiṣn al-Muslim")
                )
                Text("Their texts are not given here.").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(source.citations) { Text(verbatim: $0.citation) }
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .leftToRight)
        }
    }

    private func heading(_ text: Text) -> some View {
        text.font(.headline).accessibilityAddTraits(.isHeader)
    }

    /// The dhikr's own words stand out in the hadith, which can be long or hold a second one.
    private func marked(_ hadith: HadithText) -> AttributedString {
        var text = ArabicText.languageTagged(hadith.matn)
        guard words.origin == .dhikr, let original = words.original else { return text }
        for place in hadith.places(of: original) {
            if let range = Range(place, in: text) {
                text[range].font = .title3.weight(.semibold)
                text[range].foregroundColor = .accentColor
            }
        }
        return text
    }
}

extension PracticeSource {
    /// A passage the reader chose has nothing from the Collection under it.
    func namesCollection(for words: PracticeWords) -> Bool {
        words.origin == .dhikr || self != .none
    }
}

#if DEBUG
    #Preview {
        ReadingPreview { opening, models in
            let practice = opening.practices[0]
            SourceSheet(
                practice: practice,
                words: models.words(of: practice)
            )
        }
    }
#endif
