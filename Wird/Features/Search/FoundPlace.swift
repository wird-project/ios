import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// A part of the muṣḥaf that was named, or an āyah that says what was typed.
struct FoundPlace: View {
    let find: QuranFind
    let typed: String
    let open: (SearchView.Opened) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale

    var body: some View {
        Button {
            open(.ayah(find.place.id))
        } label: {
            switch find {
            case let .surah(surah):
                let ayat = String(localized: "\(surah.surah.ayahCount) āyāt")
                SurahRow(
                    surah: surah.surah, detail: Text(dotted: "\(ayat) · Page \(surah.start.page.written(in: locale))")
                ) {
                    Text(verbatim: surah.id.written(in: locale))
                }
            case let .juz(juz, place):
                partRow(
                    String(localized: "Juzʾ \(juz.written(in: locale))"),
                    place,
                    next: corpus.parts.start(ofJuz: juz + 1)
                )
            case let .hizb(hizb, place):
                partRow(
                    String(localized: "Ḥizb \(hizb.written(in: locale))"),
                    place,
                    next: corpus.parts.start(ofHizb: hizb + 1)
                )
            case let .page(page, place):
                SurahRow(
                    surah: place.ayah.surah,
                    title: String(localized: "Page \(page.written(in: locale))"),
                    detail: Text(dotted: "\(place.ayah.surah.name(in: locale)) · Juzʾ \(place.juz.written(in: locale))")
                ) {}
            case let .ayah(place):
                AyahRow(place: place) {}
            case let .hit(hit):
                FoundAyah(hit: hit, typed: typed)
            }
        }
        .foregroundStyle(Color(.label))
    }

    private func partRow(_ title: String, _ place: MushafPlace, next: MushafPlace?) -> some View {
        let range = corpus.range(from: place, toBefore: next, in: locale)
        return SurahRow(
            surah: place.ayah.surah, title: title,
            detail: Text(dotted: "\(range) · Page \(place.page.written(in: locale))")
        ) {}
    }
}

/// An āyah found, as the Qurʾān screens show one: its sūrah's sign, the words that matched, its place.
private struct FoundAyah: View {
    let hit: QuranSearch.Hit
    let typed: String

    @Environment(\.underlinesFound) private var underlinesFound

    var body: some View {
        let words = hit.excerpt(for: typed, underlined: underlinesFound)
        AyahRow(place: hit.ayah.place, found: (words, hit.isArabic)) {}
            .foregroundStyle(Color(.label))
    }
}
