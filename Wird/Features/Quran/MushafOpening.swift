import SwiftUI
import WirdDomain

/// A place the muṣḥaf is opened at, with the reading it goes on with.
struct MushafOpening: Identifiable {
    let id = UUID()
    let place: MushafPlace
    var recent: RecentPlace?
    /// What was looked up: it stands in full ink with the rest faded, and the look keeps no place.
    var passage: ClosedRange<Int>?
    /// The share of a Program it opens, which Done marks read. The free reading's place stays where it was.
    var share: ShareReading?
    /// What was typed in Search where its words found the āyah, which the page marks.
    var typed: String?

    /// The reading as it begins.
    var reading: MushafReading {
        var reading = MushafReading(at: place.id, goingOnFrom: recent, lookingUp: passage, share: share.map { share in
            .init(ayat: share.range.ayat.map(\.id).filter { $0 <= share.ayat.upperBound }, first: share.ayat.lowerBound)
        })
        if let typed {
            reading.find(place.id, typed: typed)
        }
        return reading
    }
}

/// One share of a reading in shares, opened from its Program.
struct ShareReading {
    let opening: ReadingOpening
    let practice: Practice
    let range: SharedRange
    let ayat: ClosedRange<Int>
    let pages: ClosedRange<Int>
    /// The range runs from al-Fātiḥah to an-Nās.
    let isKhatm: Bool
}
