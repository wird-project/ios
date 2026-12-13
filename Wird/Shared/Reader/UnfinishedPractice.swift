import SwiftUI
import WirdDomain

/// A Practice left earlier, as the end asks for it.
struct UnfinishedPractice {
    let index: Int
    let title: String
    let detail: Text?
    let share: Double

    /// The first one left in a sitting, unless it is the one on the screen.
    init?(
        of opening: ReadingOpening, besides current: Int, words: (Practice) -> PracticeWords, in locale: Locale
    ) {
        let left = opening.practices.indices.first { $0 != current && !opening.progress(at: $0).isCompleted }
        guard let left else { return nil }
        let (practice, progress) = (opening.practices[left], opening.progress(at: left))
        let passage = words(practice).finishing(in: locale)
        index = left
        title = passage ?? String(localized: "Finish Practice \((left + 1).written(in: locale))")
        share = practice.fraction(of: progress)
        if passage == nil, progress.count > 0, let total = practice.counting.number {
            detail = Text("At \(progress.count.written(in: locale)) of \(total.written(in: locale))")
        } else {
            detail = nil
        }
    }
}
