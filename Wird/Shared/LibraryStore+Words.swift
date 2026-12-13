import Foundation
import WirdDomain
import WirdStore

extension LibraryStore {
    /// Saves a Program. A reader with no Collection yet gets «My Programs» for it.
    @discardableResult
    func keep(_ draft: ProgramDraft, in locale: Locale) -> ContentID? {
        save(draft, firstCollectionNamed: String(localized: "My Programs", locale: locale))
    }

    /// The Collection a draft is kept in, or the one that will be made for it.
    func collectionName(_ id: ContentID?, in locale: Locale) -> String {
        (ownCollections.first { $0.id == id } ?? ownCollections.first)?.name
            ?? String(localized: "My Programs", locale: locale)
    }
}

extension Program {
    /// The words a Program goes by while the reader gives it no name: its first Practice's.
    static func nameTaken(
        from first: Practice?, saying words: PracticeWords?, in locale: Locale
    ) -> (text: String, isArabic: Bool) {
        if first?.selection.isWholeQuran == true {
            return (String(localized: "The Whole Qur’an", locale: locale), false)
        }
        guard let name = words?.name(in: locale), !name.text.isEmpty else {
            return (String(localized: "Untitled Program", locale: locale), false)
        }
        return name
    }
}

extension Practice {
    /// A text about to be added: once, and never yet read.
    init(adding selection: Selection) {
        self.init(id: .own(UUID()), selection: selection, goal: nil, proof: [])
    }

    /// «100 times», «100 times or more»; `nil` for one said once, or counted with no number to reach.
    func times(in locale: Locale) -> String? {
        switch counting {
        case let .upTo(total): String(localized: "\(total) times", locale: locale)
        case let .past(total): String(localized: "\(total) times or more", locale: locale)
        case .once, .unending: nil
        }
    }
}

extension String {
    /// «Dhikr · 100 times · Up next»: facts on one line, without those there are not. Formatted without isolates, as a
    /// passage isolated in an Arabic line is laid out left to right.
    static func facts(_ facts: [String?], in locale: Locale) -> String {
        let format = String(localized: "%@ · %@", locale: locale)
        return facts.compactMap(\.self).filter { !$0.isEmpty }.reduce("") { line, fact in
            line.isEmpty ? fact : String(format: format, line, fact)
        }
    }
}
