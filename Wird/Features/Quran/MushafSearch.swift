import SwiftUI
import WirdDomain
import WirdUI

/// The muṣḥaf searched from inside it: a sūrah, juzʾ, ḥizb or page by its name or number, or the āyāt that say a word.
struct MushafSearch: View {
    /// The place, and what was typed where an āyah was found by its words.
    let choose: (MushafPlace, String?) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(SearchIndex.self) private var index
    @Environment(\.dismiss) private var dismiss
    @Environment(\.goesOnlyTo) private var bounds
    @Environment(\.locale) private var locale
    @State private var typed = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        let typed = typed.trimmingCharacters(in: .whitespaces)
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    SearchField(typed: $typed, isTyping: $isTyping)
                    if typed.isEmpty {
                        heading("Sūrahs")
                        MushafSections(list: .surahs) { open($0) }
                    } else if let quran = index.texts?.quran {
                        results(quran, typed: typed)
                    } else {
                        ProgressView().frame(maxWidth: .infinity).padding(.top, 24)
                    }
                }
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("Search the Qur’an")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationBackground(Color(.systemBackground))
        .onAppear { isTyping = true }
        .onChange(of: self.typed) {
            if self.typed.contains("\n") {
                self.typed.removeAll { $0 == "\n" }
                isTyping = false
            }
        }
    }

    @ViewBuilder private func results(_ quran: QuranSearch, typed: String) -> some View {
        if let asked = quran.asked(typed) {
            if asked.isMissing {
                NoSuchAyah(asked: asked)
            }
            RowsBox(wordsStart: 76) {
                PlaceButton(place: asked.place) { open(asked.place) } label: { AyahRow(place: asked.place) {} }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
        } else {
            let found = quran.find(typed)
            if let numbered = found.numbered {
                if numbered.isEmpty {
                    EmptyWords(
                        title: "No Results for “\(typed)”",
                        line: "No sūrah, juzʾ, ḥizb or page has this number."
                    )
                    .accessibilityElement(children: .combine)
                }
                numberedRows(numbered)
            } else {
                names(found.surahs)
                texts(found, typed: typed)
            }
        }
    }

    // MARK: - Names and numbers

    @ViewBuilder private func numberedRows(_ numbered: QuranSearch.Numbered) -> some View {
        if let surah = numbered.surah {
            heading("Sūrahs")
            RowsBox(wordsStart: 76) { surahRow(surah) }.padding(.horizontal, 16)
        }
        if let juz = numbered.juz, let place = corpus.parts.start(ofJuz: juz) {
            heading("Juzʾ")
            RowsBox(wordsStart: 16) {
                row(
                    Text("Juzʾ \(juz.written(in: locale))"),
                    detail: extent(from: place, toBefore: corpus.parts.start(ofJuz: juz + 1)),
                    place
                )
            }
            .padding(.horizontal, 16)
        }
        if let hizb = numbered.hizb, let place = corpus.parts.start(ofHizb: hizb) {
            heading("Ḥizb")
            RowsBox(wordsStart: 16) {
                row(
                    Text("Ḥizb \(hizb.written(in: locale))"),
                    detail: extent(from: place, toBefore: corpus.parts.start(ofHizb: hizb + 1)),
                    place
                )
            }
            .padding(.horizontal, 16)
        }
        if let page = numbered.page, let place = index.texts?.quran.start(ofPage: page) {
            heading("Pages")
            RowsBox(wordsStart: 16) {
                row(
                    Text("Page \(page.written(in: locale))"),
                    detail: Text(
                        dotted: "\(place.ayah.surah.name(in: locale)) · Juzʾ \(place.juz.written(in: locale))"
                    ),
                    place
                )
            }
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder private func names(_ surahs: [MushafSurah]) -> some View {
        if !surahs.isEmpty {
            heading("Sūrahs")
            RowsBox(wordsStart: 76) {
                ForEach(surahs) { surahRow($0) }
            }
            .padding(.horizontal, 16)
        }
    }

    private func surahRow(_ surah: MushafSurah) -> some View {
        let length = String(localized: "\(surah.surah.ayahCount) āyāt")
        let page = surah.start.page.written(in: locale)
        return PlaceButton(place: surah.start) { open(surah.start) } label: {
            SurahRow(surah: surah.surah, detail: Text(dotted: "\(length) · Page \(page)")) {
                Text(verbatim: surah.id.written(in: locale))
            }
        }
    }

    private func row(_ name: Text, detail: Text, _ place: MushafPlace) -> some View {
        PlaceButton(place: place) { open(place) } label: {
            VStack(alignment: .leading, spacing: 2) {
                name.font(.body)
                detail
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Words

    /// The āyāt a part runs between, and the page it begins on.
    private func extent(from place: MushafPlace, toBefore next: MushafPlace?) -> Text {
        let range = corpus.range(from: place, toBefore: next, in: locale)
        return Text(dotted: "\(range) · Page \(place.page.written(in: locale))")
    }

    @ViewBuilder private func texts(_ found: QuranSearch.Found, typed: String) -> some View {
        if let hits = found.hits {
            if hits.isEmpty, found.surahs.isEmpty {
                EmptyWords(
                    title: "No Results for “\(typed)”",
                    line: """
                    Searched the text of the Qur’an and its translation. Check the spelling, or try another word.
                    """
                ) {}
                    .accessibilityElement(children: .combine)
            } else {
                if found.surahs.isEmpty {
                    quietLine(Text("No sūrah or juzʾ is called “\(typed)”."))
                }
                if !hits.isEmpty {
                    Text("\(hits.count) āyāt say “\(typed)”")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                    ForEach(hits.bySurah, id: \.first?.id) { hits in
                        surahHits(hits, typed: typed)
                    }
                }
            }
        } else if found.surahs.isEmpty {
            EmptyWords(
                title: "No Results for “\(typed)”",
                line: "Type another letter to search the text of the Qur’an."
            ) {}
                .accessibilityElement(children: .combine)
        } else {
            quietLine(Text("Type another letter to search the text of the Qur’an."))
        }
    }

    private func surahHits(_ hits: [QuranSearch.Hit], typed: String) -> some View {
        Section {
            ForEach(hits) { hit in
                let isOutside = bounds?.contains(hit.ayah.place.id) == false
                Button { open(hit.ayah.place, typed: typed) } label: {
                    HitRow(hit: hit, typed: typed).opacity(isOutside ? 0.4 : 1)
                }
                .buttonStyle(.plain)
                .disabled(isOutside)
                if hit.id != hits.last?.id {
                    Divider()
                }
            }
        } header: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: hits[0].ayah.place.ayah.surah.name(in: locale))
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(hits.count) āyāt")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 20)
            .padding(.bottom, 6)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Parts

    private func heading(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.headline)
            .padding(.horizontal, 16)
            .padding(.top, 22)
            .padding(.bottom, 6)
            .accessibilityAddTraits(.isHeader)
    }

    private func quietLine(_ words: Text) -> some View {
        words
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 12)
    }

    private func open(_ place: MushafPlace, typed: String? = nil) {
        choose(place, typed)
        dismiss()
    }
}

/// Search's own field, in the list: the sheet's bar keeps its title, and no Cancel stands beside it.
private struct SearchField: View {
    @Binding var typed: String
    let isTyping: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Sūrah, juzʾ, ḥizb, page or word", text: $typed, axis: .vertical)
                // A field that may hold more than one line has no name of its own.
                .accessibilityLabel("Search the Qur’an")
                .lineLimit(1)
                .focused(isTyping)
                .submitLabel(.search)
                .autocorrectionDisabled()
            Button("Clear", systemImage: "xmark.circle.fill") { typed = "" }
                .labelStyle(.iconOnly)
                .foregroundStyle(.tertiary)
                .buttonStyle(.plain)
                .opacity(typed.isEmpty ? 0 : 1)
                .accessibilityHidden(typed.isEmpty)
                .disabled(typed.isEmpty)
        }
        .padding(.leading, 12)
        .padding(.trailing, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .background(Color(.tertiarySystemFill), in: .capsule)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }
}

#if DEBUG
    #Preview {
        MushafSearch { _, _ in }.models(.bundledPreview(language: .english))
    }
#endif
