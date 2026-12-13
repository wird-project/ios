import Foundation
import WirdDomain

/// What a share is called: its juzʾ, ḥizb or pages, and the āyāt it runs between.
struct ShareWords {
    let unit: Share.Unit
    let locale: Locale
    /// Whether the whole reading stays in one sūrah, so a share is told by its āyāt alone.
    let isOneSurah: Bool
    let ayah: (Int) -> AyahReference?

    init(
        _ range: SharedRange, by unit: Share.Unit, in corpus: Corpus, locale: Locale
    ) {
        let ayah = { (id: Int) in corpus.read("An āyah's place") { try $0.ayahReference(ayahID: id) } }
        self.ayah = ayah
        self.unit = unit
        self.locale = locale
        let (first, last) = (range.ayat.first.flatMap { ayah($0.id) }, range.ayat.last.flatMap { ayah($0.id) })
        isOneSurah = first?.surah.id == last?.surah.id
    }

    /// «Juzʾ 12», «Pages 2 to 6»; a share of āyāt goes by its bounds.
    func title(of share: ArraySlice<SharedRange.Ayah>) -> String {
        let (first, last) = (share.first?.unit ?? 0, share.last?.unit ?? 0)
        func spanning(_ name: (String) -> String) -> String {
            let (from, until) = (name(first.written(in: locale)), name(last.written(in: locale)))
            guard first != last else { return from }
            return String(localized: "\(from) to \(until)", locale: locale)
        }
        switch unit {
        case .juz: return spanning { String(localized: "Juzʾ \($0)", locale: locale) }
        case .hizb: return spanning { String(localized: "Ḥizb \($0)", locale: locale) }
        case .pages:
            let (from, until) = (first.written(in: locale), last.written(in: locale))
            guard first != last else { return String(localized: "Page \(from)", locale: locale) }
            return String(localized: "Pages \(from) to \(until)", locale: locale)
        case .ayat, .whole: return around(share)
        }
    }

    /// The āyāt, where the title does not give them already, and whether it is the next.
    func line(of share: ArraySlice<SharedRange.Ayah>, isNext: Bool) -> String? {
        let next = isNext ? String(localized: "readings.up-next", locale: locale) : nil
        guard unit != .ayat, unit != .whole else { return next }
        return .facts([around(share), next], in: locale)
    }

    private func around(_ share: ArraySlice<SharedRange.Ayah>) -> String {
        guard let first = share.first.flatMap({ ayah($0.id) }), let last = share.last.flatMap({ ayah($0.id) }) else {
            return ""
        }
        guard isOneSurah, first.id != last.id else { return first.range(to: last, in: locale) }
        return String(
            localized: "Āyāt \(first.ayahInSurah.written(in: locale)) to \(last.ayahInSurah.written(in: locale))",
            locale: locale
        )
    }
}
