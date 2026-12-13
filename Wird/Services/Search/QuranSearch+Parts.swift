import Foundation
import WirdDomain

nonisolated extension QuranSearch {
    /// The parts of the muṣḥaf that were named, or the āyāt that say the words.
    struct Parts {
        var surahs: [MushafSurah] = []
        var juz: [JuzReference] = []
        var hizb: [JuzReference] = []
        var hits: [Hit] = []

        var isEmpty: Bool { surahs.isEmpty && juz.isEmpty && hizb.isEmpty && hits.isEmpty }
    }

    /// What a Program can read of what was found: a page is not a part it has.
    func parts(_ typed: String, juz: [JuzReference], hizb: [JuzReference]) -> Parts {
        if let asked = asked(typed) {
            return Parts(hits: ayat.filter { !asked.isMissing && $0.place.id == asked.place.id }.map {
                Hit(ayah: $0, isArabic: $0.translation == nil)
            })
        }
        let found = find(typed)
        if let numbered = found.numbered {
            return Parts(
                surahs: numbered.surah.map { [$0] } ?? [],
                juz: juz.filter { $0.id == numbered.juz },
                hizb: hizb.filter { $0.id == numbered.hizb }
            )
        }
        return Parts(surahs: found.surahs, hits: found.hits ?? [])
    }
}
