import Foundation
import WirdDomain

extension Share {
    /// «1 Juzʾ», «5 Pages».
    func words(in locale: Locale) -> String {
        switch unit {
        case .juz: String(localized: "share.juz \(amount)", locale: locale)
        case .hizb: String(localized: "share.hizb \(amount)", locale: locale)
        case .pages: String(localized: "share.pages \(amount)", locale: locale)
        case .ayat: String(localized: "share.ayat \(amount)", locale: locale)
        case .whole: String(localized: "All of It", locale: locale)
        }
    }

    /// «A juzʾ», «5 pages», inside an English sentence.
    func amount(in locale: Locale) -> String {
        switch unit {
        case .juz: String(localized: "amount.juz \(amount)", locale: locale)
        case .hizb: String(localized: "amount.hizb \(amount)", locale: locale)
        case .pages: String(localized: "amount.page \(amount)", locale: locale)
        case .ayat: String(localized: "amount.ayah \(amount)", locale: locale)
        case .whole: String(localized: "All of It", locale: locale)
        }
    }
}
