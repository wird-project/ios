import WirdDomain
import WirdStore

/// Words read the moment a row first asks for them, so that no row is drawn empty and then grows.
@MainActor final class ReadWords<Key: Hashable> {
    private var kept: [Key: PracticeWords] = [:]

    func of(
        _ key: Key, _ practice: @autoclosure () -> Practice, in corpus: Corpus, notes: NoteStore
    ) -> PracticeWords {
        if let words = kept[key] {
            return words
        }
        let words = corpus.words(of: practice(), notes: notes)
        kept[key] = words
        return words
    }
}
