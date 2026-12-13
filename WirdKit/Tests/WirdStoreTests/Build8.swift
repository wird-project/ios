import Foundation
import WirdDomain
@testable import WirdStore

/// What the store in `Fixtures/build-8.store` holds. Build 8's own code wrote that file from these values: every kind
/// of row, and every form of what a row keeps as text. Neither is ever changed: a later version gets its own store.
enum Build8 {
    static let prayerParameters = PrayerParameters(
        method: .custom, madhhab: .hanafi, highLatitudeRule: .seventhOfTheNight,
        customAngles: TwilightAngles(fajr: 19.5, isha: 17.5)
    )

    static let collections = [
        OwnCollection(id: .own(id(1)), name: "Evenings", summary: "At home", position: 0, colour: .emerald),
        OwnCollection(id: .own(id(2)), name: "Travel", summary: nil, position: 1, colour: .parchment),
    ]

    /// By the Collection that holds them.
    static let programs: [[Program]] = [
        [
            program(11, at: 0, "Every Selection", Schedule(resets: .daily, daily: hours(.fajr, -10, .dhuhr, 5)), [
                practice(1100, .dhikr(dhikrID: 15), Goal(count: 33, open: false)),
                practice(1101, .dhikr(dhikrID: 16), Goal(count: 100, open: true)),
                practice(1102, .dhikr(dhikrID: 17), .counted),
                practice(1103, .quranAyah(ayahID: 2255)),
                practice(1104, .quranAyahRange(fromAyahID: 3190, toAyahID: 3200)),
                practice(1105, .quranSurah(surahID: 112), Goal(count: 3, open: false)),
                practice(1106, .quranSurahRange(startSurahID: 113, count: 2)),
                practice(1107, .quranJuz(juzID: 30)),
                practice(1108, .quranJuzRange(startJuzID: 29, count: 2)),
                practice(1109, .quranHizb(hizbID: 60)),
                practice(1110, .quranHizbRange(startHizbID: 59, count: 2)),
                practice(1111, .note(noteID: id(51)), Goal(count: 1, open: false)),
            ], summary: "All ten", source: 101),
            program(12, at: 1, "No time", nil, [practice(1200, .dhikr(dhikrID: 18))]),
            program(13, at: 2, nil, Schedule(
                resets: .weekly, daily: hours(.sunrise, 0, .asr, 0), weekly: WeeklyDays(days: Weekday.allCases),
                weekStart: .sat
            ), []).unnamed(goingBy: ("", false)),
            program(14, at: 3, "White days", Schedule(
                resets: .monthly, daily: nil, monthly: MonthlyHijriDays(hijriDays: [13, 14, 15])
            ), []),
            program(15, at: 4, "Each month", Schedule(
                resets: .yearly, daily: hours(.isha, 0, .middleOfNight, 0),
                yearly: YearlyHijriMonths(hijriMonths: HijriMonth.allCases)
            ), []),
        ],
        [
            reading(21, at: 0, .never, Share(amount: 2, unit: .juz)),
            reading(22, at: 1, .never, Share(amount: 1, unit: .hizb)),
            reading(23, at: 2, .yearly, Share(amount: 5, unit: .pages)),
            reading(24, at: 3, .monthly, Share(amount: 20, unit: .ayat)),
            reading(25, at: 4, .weekly, .whole),
        ],
    ]

    static let entries = [
        Entry(id: id(31), programID: .shipped(2701), position: 0),
        Entry(
            id: id(32), programID: .own(id(11)), position: 1, time: hours(.maghrib, -30, .maghrib, 0),
            reminder: Reminder(first: -15, second: -5, isQuiet: true, skipsIfRead: false, words: "Before the guests")
        ),
        Entry(
            id: id(33), programID: .own(id(21)), position: 2, time: hours(.lastThirdOfNight, 0, .fajr, 0),
            reminder: Reminder()
        ),
    ]

    /// The newest first.
    static let sittings = [
        Sitting(
            id: id(41), programID: .own(id(21)), entryID: id(33), openedAt: day(9), day: day(9.5),
            periodStart: day(0), periodEnd: ResetPeriod.openEnd, begunAt: day(9.01), endedAt: nil, isCarriedOver: true,
            portion: programs[1][0].practices,
            progress: [.own(id(2100)): PracticeProgress(place: 2141, openings: [
                PracticeProgress.Opening(openedAt: day(8), fromAyahID: 1001, throughAyahID: 2141, isRead: true),
                PracticeProgress.Opening(openedAt: day(9), fromAyahID: 2142, throughAyahID: 2200, isRead: false),
            ])]
        ),
        Sitting(
            id: id(42), programID: .shipped(2701), entryID: id(31), openedAt: day(5), day: nil,
            periodStart: day(5), periodEnd: day(5.25), begunAt: day(5.1), endedAt: day(5.2), isCarriedOver: false,
            portion: [
                Practice(
                    id: .shipped(270_101), selection: .dhikr(dhikrID: 75), goal: Goal(count: 3, open: false),
                    proof: [19, 20]
                ),
                Practice(id: .shipped(270_102), selection: .quranAyah(ayahID: 2255), goal: nil, proof: []),
            ],
            progress: [
                .shipped(270_101): PracticeProgress(count: 3, isCompleted: true),
                .shipped(270_102): PracticeProgress(isCompleted: true),
            ]
        ),
    ]

    static let noteSets = [NoteSet(id: id(50), name: "Mine", position: 0)]
    static let notes = [
        NoteText(id: id(51), title: "For the road", body: "Two lines\nof my own"),
        NoteText(id: id(52), title: "", body: "No title"),
    ]

    static let bookmarks = [
        Bookmark(id: id(61), ayahID: 2255, keptAt: day(2), position: -1),
        Bookmark(id: id(62), ayahID: 18010, keptAt: day(1), position: 0),
    ]

    /// The newest first.
    static let recentPlaces = [
        RecentPlace(id: id(71), ayahID: 36001, isMarked: true, leftAt: day(7)),
        RecentPlace(id: id(72), ayahID: 67005, isMarked: false, leftAt: day(6)),
    ]

    static let chosenPictures: [ContentID: String] = [.own(id(11)): "night", .shipped(2701): "dawn"]

    static let photos: [ContentID: ProgramPhoto] = [
        .own(id(12)): ProgramPhoto(
            data: Data([0xFF, 0xD8, 0xFF, 0xD9]), crop: CGRect(x: 0.125, y: 0.25, width: 0.5, height: 0.75)
        ),
    ]

    static func id(_ number: Int) -> UUID {
        UUID(uuidString: String(format: "B8000000-0000-4000-8000-%012d", number))!
    }

    static func day(_ days: Double) -> Date {
        Date(timeIntervalSince1970: 1_787_100_000 + days * 86400)
    }

    private static func hours(
        _ from: PrayerAnchor, _ fromOffset: Int, _ until: PrayerAnchor, _ untilOffset: Int
    ) -> DailyWindow {
        DailyWindow(
            from: AnchoredTime(anchor: from, offsetMinutes: fromOffset),
            until: AnchoredTime(anchor: until, offsetMinutes: untilOffset)
        )
    }

    private static func practice(
        _ number: Int, _ selection: Selection, _ goal: Goal? = nil, share: Share? = nil
    ) -> Practice {
        Practice(id: .own(id(number)), selection: selection, goal: goal, share: share, proof: [])
    }

    private static func program(
        _ number: Int, at position: Int, _ name: String?, _ schedule: Schedule?, _ practices: [Practice],
        summary: String? = nil, source: Int? = nil, isReading: Bool = false
    ) -> Program {
        Program(
            id: .own(id(number)), position: position, name: name, arabicName: nil, summary: summary,
            sourceID: source.map(ContentID.shipped), schedule: schedule, practices: practices, isReading: isReading
        )
    }

    private static func reading(_ number: Int, at position: Int, _ resets: Schedule.Reset, _ share: Share) -> Program {
        program(
            number, at: position, "Reading", Schedule(resets: resets, daily: hours(.asr, 0, .maghrib, 0)),
            [practice(number * 100, .quranJuzRange(startJuzID: 1, count: 30), share: share)], isReading: true
        )
    }
}
