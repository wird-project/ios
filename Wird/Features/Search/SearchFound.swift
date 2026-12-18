import Foundation
import WirdDomain

/// What the Library's search found, kind by kind, and the order the kinds stand in.
nonisolated struct SearchFound: Sendable {
    enum Kind: Hashable { case programs, notes, adhkar }

    /// How many of a kind stand under its heading before «All N».
    static let shown = 3

    var typed = ""
    /// The reader's own, which stand with the Programs and before them.
    var collections: [OwnCollection] = []
    var programs: [Program] = []
    var adhkar: [DhikrText] = []
    var notes: [NoteText] = []
    /// Where nothing was found, a word one letter off what was typed, as the texts write it.
    var nearest: String?

    var inPrograms: [ProgramFind] { collections.map(ProgramFind.collection) + programs.map(ProgramFind.program) }

    var isEmpty: Bool { kinds.isEmpty }

    /// The kinds that found something, in the order they stand: the Notes right after the Programs (docs/rules.md, the
    /// never-list, 15).
    var kinds: [Kind] {
        [Kind.programs, .notes, .adhkar].filter { count(of: $0) > 0 }
    }

    func count(of kind: Kind) -> Int {
        switch kind {
        case .programs: collections.count + programs.count
        case .notes: notes.count
        case .adhkar: adhkar.count
        }
    }
}

extension SearchFound {
    /// What VoiceOver hears of it: how many of each kind, or what the page says where there is none.
    func said(in locale: Locale) -> String {
        guard !isEmpty else {
            return nearest.map { nothingFound(typed, "Did you mean “\($0)”?", in: locale) }
                ?? nothingFound(typed, in: locale)
        }
        return kinds.map { said($0, in: locale) }.formatted(.list(type: .and, width: .narrow).locale(locale))
    }

    private func said(_ kind: Kind, in locale: Locale) -> String {
        let count = count(of: kind)
        return switch kind {
        case .programs: String(localized: "\(count) Programs", locale: locale)
        case .notes: String(localized: "notes \(count)", locale: locale)
        case .adhkar: String(localized: "\(count) adhkar", locale: locale)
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
