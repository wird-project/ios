import Foundation
import WirdDomain
import WirdStore

/// What the reader chose so far in the first open, kept with the step so that leaving halfway comes back to it.
struct FirstOpenChoices: Codable, Equatable {
    /// The shipped Programs switched on, by their numbers: Morning and Evening to begin with.
    var programs: Set<Int> = [2701, 2702]
    /// How much of the Qurʾān is read each day, where a reading is chosen.
    var quran: Share?
    /// The Programs whose reminder is switched off.
    var quiet: Set<Int> = []
    var isQuranQuiet = false

    var isEmpty: Bool { programs.isEmpty && quran == nil }

    init() {}

    /// What was kept, or what the first open begins with.
    init(_ kept: Data?) {
        self = kept.flatMap { try? JSONDecoder().decode(Self.self, from: $0) } ?? Self()
    }

    var kept: Data? { try? JSONEncoder().encode(self) }

    /// The chosen Programs, in the Collections' order.
    func programs(among shipped: [Program]) -> [Program] {
        shipped.filter { $0.id.shippedID.map(programs.contains) ?? false }
    }

    /// The chosen Programs said at a time of the day, which can be reminded.
    func timed(among shipped: [Program]) -> [Program] {
        programs(among: shipped).filter { $0.schedule.map { $0.hours != nil && !$0.isAllDay } ?? false }
    }

    /// Whether something chosen has a time to be reminded at: a Qurʾān reading is reminded at Fajr.
    func isTimed(among shipped: [Program]) -> Bool {
        quran != nil || !timed(among: shipped).isEmpty
    }

    /// Whether a reminder is left on.
    func reminds(among shipped: [Program]) -> Bool {
        (quran != nil && !isQuranQuiet) || timed(among: shipped).contains { !isQuiet($0) }
    }

    func isQuiet(_ program: Program) -> Bool {
        program.id.shippedID.map(quiet.contains) ?? false
    }
}

extension FirstOpenChoices {
    /// Open all day, so its reminder comes at Fajr; it goes on from share to share.
    private static let quranSchedule = Schedule(resets: .never, daily: DailyWindow(
        from: AnchoredTime(anchor: .fajr, offsetMinutes: 0), until: AnchoredTime(anchor: .fajr, offsetMinutes: 0)
    ))

    /// Puts what was chosen in My Wird: a Qurʾān reading first, then the Programs in the Collections' order. What is
    /// there already stays as it is: the app may have been closed while it kept them.
    func keep(in library: LibraryStore, and myWird: MyWirdStore, reminding: Bool, locale: Locale) {
        let there = Set(myWird.entries.map(\.programID))
        if let quran {
            let made = library.programs.first { $0.id.shippedID == nil && $0.sharedPractice?.share == quran }?.id
            if let id = made ?? library.keep(reading(of: quran, in: locale), in: locale), !there.contains(id) {
                myWird.add(id, reminder: reminding && !isQuranQuiet ? Reminder(first: 0) : nil)
            }
        }
        let timed = Set(timed(among: library.programs).map(\.id))
        for program in programs(among: library.programs) where !there.contains(program.id) {
            let isReminded = reminding && timed.contains(program.id) && !isQuiet(program)
            myWird.add(program.id, reminder: isReminded ? Reminder(first: 0) : nil)
        }
    }

    /// The whole Qurʾān in shares.
    private func reading(of share: Share, in locale: Locale) -> ProgramDraft {
        var reading = Practice(adding: .quranSurahRange(startSurahID: 1, count: 114))
        reading.share = share
        var draft = ProgramDraft(in: nil, holding: [reading], isReading: true)
        draft.name = String(localized: "Qur’an reading", locale: locale)
        (draft.schedule, draft.isInMyWird) = (Self.quranSchedule, false)
        return draft
    }
}
