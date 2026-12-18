import Foundation
import WirdDomain

/// What a search found, kind by kind, and the order the kinds stand in.
nonisolated struct SearchFound: Sendable {
    enum Kind: Hashable { case programs, quran, adhkar, notes }
    /// What the Search tab's switch shows, or the Library's own search, which leaves the Qurʾān to its tab.
    enum Scope: Hashable { case all, programs, texts, library }

    var typed = ""
    /// The reader's own, which stand with the Programs and before them.
    var collections: [OwnCollection] = []
    var programs: [Program] = []
    /// The sūrah, juzʾ, ḥizb, page or āyah that was named, before the āyāt that say what was typed.
    var places: [QuranFind] = []
    var ayat: [QuranSearch.Hit] = []
    var adhkar: [DhikrText] = []
    var notes: [NoteText] = []
    /// An āyah asked of a sūrah that has fewer: the sūrah, and the number asked.
    var missing: QuranSearch.Asked?
    /// Where nothing was found, a word one letter off what was typed, as the texts write it.
    var nearest: String?

    var inPrograms: [ProgramFind] { collections.map(ProgramFind.collection) + programs.map(ProgramFind.program) }

    var quran: [QuranFind] { places + ayat.map(QuranFind.hit) }
    var isEmpty: Bool { kinds(in: .all).isEmpty }

    /// The kinds that found something, in the order they stand. Among the texts the Qurʾān leads, then the adhkār, then
    /// the Notes, and it comes before the Programs too where it was named; the Library puts the Notes right after the
    /// Programs (docs/rules.md, Rule 10 and the never-list, 15).
    func kinds(in scope: Scope) -> [Kind] {
        let order: [Kind] = switch scope {
        case .all: places.isEmpty ? [.programs, .quran, .adhkar, .notes] : [.quran, .programs, .adhkar, .notes]
        case .programs: [.programs]
        case .texts: [.quran, .adhkar, .notes]
        case .library: [.programs, .notes, .adhkar]
        }
        return order.filter { count(of: $0) > 0 }
    }

    func count(of kind: Kind) -> Int {
        switch kind {
        case .programs: collections.count + programs.count
        case .quran: quran.count
        case .adhkar: adhkar.count
        case .notes: notes.count
        }
    }

    /// How many of a kind stand under its heading before «All N»: every Program where only they are shown, and every
    /// place named.
    func shown(of kind: Kind, in scope: Scope) -> Int {
        switch kind {
        case .programs where scope == .programs: .max
        case .quran: places.count + 3
        default: 3
        }
    }
}

extension SearchFound {
    /// What VoiceOver hears of it: how many of each kind, or what the page says where there is none.
    func said(in scope: Scope, locale: Locale) -> String {
        if let missing {
            let name = missing.surah.surah.name(in: locale)
            let (surah, ayah) = (missing.surah.id.written(in: locale), missing.ayah.written(in: locale))
            let title = String(localized: "No Āyah \(surah):\(ayah) in \(name)", locale: locale)
            let line = String(localized: "\(name) has \(missing.surah.surah.ayahCount) āyāt.", locale: locale)
            return String(localized: "\(title), \(line)", locale: locale)
        }
        guard !isEmpty else {
            return nearest.map { nothingFound(typed, "Did you mean “\($0)”?", in: locale) }
                ?? nothingFound(typed, in: locale)
        }
        let kinds = kinds(in: scope)
        guard !kinds.isEmpty else { return nothingFound(typed, nil, in: locale) }
        return kinds.map { said($0, in: locale) }.formatted(.list(type: .and, width: .narrow).locale(locale))
    }

    private func said(_ kind: Kind, in locale: Locale) -> String {
        let count = count(of: kind)
        return switch kind {
        case .programs: String(localized: "\(count) Programs", locale: locale)
        case .quran: String(localized: "\(count) in the Qur’an", locale: locale)
        case .adhkar: String(localized: "\(count) adhkar", locale: locale)
        case .notes: String(localized: "notes \(count)", locale: locale)
        }
    }
}

/// A Collection of the reader's own or a Program, found by its name or by what it holds.
nonisolated enum ProgramFind: Identifiable, Sendable {
    case collection(OwnCollection)
    case program(Program)

    var id: ContentID {
        switch self {
        case let .collection(collection): collection.id
        case let .program(program): program.id
        }
    }
}

/// A part of the muṣḥaf found by its name or number, or an āyah found by its words.
nonisolated enum QuranFind: Identifiable, Sendable {
    case surah(MushafSurah)
    case juz(Int, MushafPlace)
    case hizb(Int, MushafPlace)
    case page(Int, MushafPlace)
    case ayah(MushafPlace)
    case hit(QuranSearch.Hit)

    var id: String {
        switch self {
        case let .surah(surah): "s\(surah.id)"
        case let .juz(juz, _): "j\(juz)"
        case let .hizb(hizb, _): "h\(hizb)"
        case let .page(page, _): "p\(page)"
        case let .ayah(place): "a\(place.id)"
        case let .hit(hit): "\(hit.id)"
        }
    }

    var place: MushafPlace {
        switch self {
        case let .surah(surah): surah.start
        case let .juz(_, place), let .hizb(_, place), let .page(_, place), let .ayah(place): place
        case let .hit(hit): hit.ayah.place
        }
    }
}
