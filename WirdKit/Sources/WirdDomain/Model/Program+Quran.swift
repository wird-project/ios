public extension Program {
    /// A Qur'an Reading, or a Program that is one reading of a sūrah or more.
    var readsTheQuran: Bool {
        if isReading || practices.contains(where: { $0.share != nil }) {
            return true
        }
        guard practices.count == 1, let selection = practices.first?.selection else { return false }
        return switch selection {
        case .quranSurah, .quranSurahRange, .quranJuz, .quranJuzRange, .quranHizb, .quranHizbRange: true
        default: false
        }
    }
}
