import SwiftUI
import WirdDomain

/// A Program opened to be said, with the sitting it goes on with.
struct ReadingOpening {
    let program: Program
    let entry: MyWirdEntry?
    let door: ReadingDoor
    /// The time it belongs to, as it was when it was opened.
    let time: ReadingTime
    /// Whether it was begun from its beginning beside a sitting already there.
    let isAgain: Bool
    var sitting: Sitting {
        didSet { practices = sitting.counting(program.practices) }
    }

    /// The Program's Practices, with the numbers this sitting counts them by.
    private(set) var practices: [Practice]

    init(
        program: Program, entry: MyWirdEntry?, door: ReadingDoor, time: ReadingTime, isAgain: Bool, sitting: Sitting
    ) {
        self.program = program
        self.entry = entry
        self.door = door
        self.time = time
        self.isAgain = isAgain
        self.sitting = sitting
        practices = sitting.counting(program.practices)
    }
}

// MARK: - In words

extension ReadingOpening {
    /// «Practice 2 of 5».
    func place(of index: Int, in locale: Locale) -> Text {
        Text("Practice \((index + 1).written(in: locale)) of \(practices.count.written(in: locale))")
    }

    func progress(at index: Int) -> PracticeProgress {
        sitting[practices[index].id]
    }

    /// Where a Practice's count stands, as VoiceOver says it.
    func spokenCount(at index: Int, in locale: Locale) -> Text {
        practices[index].spoken(of: progress(at: index), isOwn: program.id.ownID != nil, in: locale)
    }

    /// What VoiceOver says as the end comes: whether all is complete, and the first thing it offers.
    func spokenEnd(_ unfinished: UnfinishedPractice?, next: Program?, in locale: Locale) -> String {
        let isSaid = sitting.isComplete(over: practices)
        let name = next?.display(arabicUI: locale.language.languageCode == .arabic)?.text
        let offer = unfinished?.title ?? name.map { String(localized: "Next: \($0)") }
            ?? String(localized: isSaid ? "Done" : "Later")
        return isSaid ? String(localized: "\(String(localized: "All complete")), \(offer)") : offer
    }

    /// What is left, as VoiceOver says the line under the Program's name.
    func spokenRest(in locale: Locale) -> Text {
        let left = practices.indices.filter { !progress(at: $0).isCompleted }
        let names = left.prefix(3).map { ($0 + 1).written(in: locale) }
        let (said, all) = ((practices.count - left.count).written(in: locale), practices.count.written(in: locale))
        return switch left.count {
        case 0: Text("All complete")
        case 1: Text("Practice \(names[0]) is left")
        case 2: Text("Practices \(names[0]) and \(names[1]) are left")
        case 3: Text("Practices \(names[0]), \(names[1]) and \(names[2]) are left")
        default: Text("\(said) of \(all) complete")
        }
    }
}
