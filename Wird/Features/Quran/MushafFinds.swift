import SwiftUI
import WirdDomain
import WirdUI

/// What a search of the Qurʾān finds: a sūrah, juzʾ, ḥizb or page by its name or number, or the āyāt that say a word.
struct MushafFinds: View {
    /// Trimmed, and never empty.
    let typed: String
    /// The place, and what was typed where an āyah was found by its words.
    let open: (MushafPlace, String?) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(SearchIndex.self) private var index
    @Environment(\.goesOnlyTo) private var bounds
    @Environment(\.locale) private var locale

    var body: some View {
        if let quran = index.texts?.quran {
            results(quran)
        } else {
            ProgressView().frame(maxWidth: .infinity).padding(.top, 24)
        }
    }

    @ViewBuilder private func results(_ quran: QuranSearch) -> some View {
        if let asked = quran.asked(typed) {
            if asked.isMissing {
                NoSuchAyah(asked: asked)
            }
            RowsBox(wordsStart: 76) {
                PlaceButton(place: asked.place) { open(asked.place, nil) } label: { AyahRow(place: asked.place) {} }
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
                texts(found)
            }
        }
    }

    // MARK: - Names and numbers

    @ViewBuilder private func numberedRows(_ numbered: QuranSearch.Numbered) -> some View {
        if let surah = numbered.surah {
            Self.heading("Sūrahs")
            RowsBox(wordsStart: 76) { surahRow(surah) }.padding(.horizontal, 16)
        }
        if let juz = numbered.juz, let place = corpus.parts.start(ofJuz: juz) {
            Self.heading("Juzʾ")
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
            Self.heading("Ḥizb")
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
            Self.heading("Pages")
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
            Self.heading("Sūrahs")
            RowsBox(wordsStart: 76) {
                ForEach(surahs) { surahRow($0) }
            }
            .padding(.horizontal, 16)
        }
    }

    private func surahRow(_ surah: MushafSurah) -> some View {
        let length = String(localized: "\(surah.surah.ayahCount) āyāt")
        let page = surah.start.page.written(in: locale)
        return PlaceButton(place: surah.start) { open(surah.start, nil) } label: {
            SurahRow(surah: surah.surah, detail: Text(dotted: "\(length) · Page \(page)")) {
                Text(verbatim: surah.id.written(in: locale))
            }
        }
    }

    private func row(_ name: Text, detail: Text, _ place: MushafPlace) -> some View {
        PlaceButton(place: place) { open(place, nil) } label: {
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

    @ViewBuilder private func texts(_ found: QuranSearch.Found) -> some View {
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
                        surahHits(hits)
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

    private func surahHits(_ hits: [QuranSearch.Hit]) -> some View {
        Section {
            ForEach(hits) { hit in
                let isOutside = bounds?.contains(hit.ayah.place.id) == false
                Button { open(hit.ayah.place, typed) } label: {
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

    /// A heading over a kind of what was found, and over the sūrahs before anything is typed.
    static func heading(_ title: LocalizedStringKey) -> some View {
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
}
