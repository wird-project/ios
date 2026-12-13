import Foundation
import WirdDomain

nonisolated extension SpanLabel {
    func name(in locale: Locale) -> String {
        let sura = locale.language.languageCode == .arabic ? arabicName : latinName
        func ayah(_ key: String) -> String {
            Self.ayahNumber(key).written(in: locale)
        }
        func between(_ first: String, _ last: String) -> String {
            String(localized: "\(first) to \(last)", locale: locale)
        }
        func numbered(_ name: String?, _ rest: String) -> String {
            "\(name ?? "") \(rest)"
        }

        switch reference {
        case let .ayah(key):
            return numbered(sura?.start, ayah(key))
        case let .ayahRange(from, through, true):
            return numbered(sura?.start, "\(ayah(from))–\(ayah(through))")
        case let .ayahRange(from, through, false):
            return between(numbered(sura?.start, ayah(from)), numbered(sura?.end, ayah(through)))
        case .surah:
            let start = sura?.start ?? ""
            return String(localized: "reading.surah", defaultValue: "\(start)", locale: locale)
        case .surahRange:
            return between(sura?.start ?? "", sura?.end ?? "")
        case let .juz(from, through):
            let first = String(localized: "Juzʾ \(from.written(in: locale))", locale: locale)
            return from == through
                ? first
                : between(first, String(localized: "Juzʾ \(through.written(in: locale))", locale: locale))
        case let .hizb(from, through):
            let first = String(localized: "Ḥizb \(from.written(in: locale))", locale: locale)
            return from == through
                ? first
                : between(first, String(localized: "Ḥizb \(through.written(in: locale))", locale: locale))
        }
    }

    /// «Al-Kahf 18:1–10», «An-Nabaʾ 1 to An-Nās 6»: as an editor names it, with its sūrah's number.
    func withItsNumber(in locale: Locale) -> String {
        let sura = (locale.language.languageCode == .arabic ? arabicName : latinName)?.start ?? ""
        func split(_ key: String) -> (sura: String, ayah: String) {
            let parts = key.split(separator: ":").compactMap { Int($0)?.written(in: locale) }
            return (parts.first ?? "", parts.last ?? "")
        }
        switch reference {
        case let .ayah(key):
            let (number, ayah) = split(key)
            return String(localized: "ayah-range \(sura) \(number) \(ayah)", locale: locale)
        case let .ayahRange(from, through, true):
            let (number, first) = split(from)
            let last = split(through).ayah
            let range = first == last ? first : "\(first)–\(last)"
            return String(localized: "ayah-range \(sura) \(number) \(range)", locale: locale)
        default:
            return name(in: locale)
        }
    }

    /// An āyah's number in its sūrah, from «2:255» or from the number alone.
    static func ayahNumber(_ key: String) -> Int {
        key.split(separator: ":").last.flatMap { Int($0) } ?? 0
    }
}
