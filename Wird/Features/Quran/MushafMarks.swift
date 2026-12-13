import WirdDomain

/// How a page stands beside its print: the āyah the reader stopped at, and the passage looked up, with the rest faded.
struct MushafMarks: Equatable {
    var stopped: Int?
    /// The āyāt kept with a bookmark, where the Qur'an is read freely; `nil` where none can be.
    var bookmarked: Set<Int>?
    var lookedUp: MushafReading.LookUp?

    /// A banner and a basmala go with the āyah under them; `nil` is one whose sūrah begins on the next page.
    func fades(_ ayahID: Int?, on page: MushafPage) -> Bool {
        guard let ayat = lookedUp?.ayat, page.ayat.contains(where: { ayat.contains($0.id) }) else { return false }
        return ayahID.map { !ayat.contains($0) } ?? true
    }
}
