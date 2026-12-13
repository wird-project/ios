import Foundation
import Testing
@testable import WirdDomain

private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
    try JSONDecoder().decode(T.self, from: Data(json.utf8))
}

private let sampleNoteID = UUID(uuidString: "E2400000-0000-4000-8000-000000000001") ?? UUID()

private let frozenContract: [(String, Selection)] = [
    (#"{"kind":"dhikr","dhikr_id":15}"#, .dhikr(dhikrID: 15)),
    (#"{"kind":"quran_ayah","ayah_id":2255}"#, .quranAyah(ayahID: 2255)),
    (
        #"{"kind":"quran_ayah_range","from_ayah_id":3190,"to_ayah_id":3200}"#,
        .quranAyahRange(fromAyahID: 3190, toAyahID: 3200)
    ),
    (#"{"kind":"quran_surah","surah_id":112}"#, .quranSurah(surahID: 112)),
    (
        #"{"kind":"quran_surah_range","start_surah_id":113,"count":2}"#,
        .quranSurahRange(startSurahID: 113, count: 2)
    ),
    (#"{"kind":"quran_juz","juz_id":30}"#, .quranJuz(juzID: 30)),
    (
        #"{"kind":"quran_juz_range","start_juz_id":29,"count":2}"#,
        .quranJuzRange(startJuzID: 29, count: 2)
    ),
    (#"{"kind":"quran_hizb","hizb_id":60}"#, .quranHizb(hizbID: 60)),
    (
        #"{"kind":"quran_hizb_range","start_hizb_id":59,"count":2}"#,
        .quranHizbRange(startHizbID: 59, count: 2)
    ),
    (#"{"kind":"note","note_id":"\#(sampleNoteID.uuidString)"}"#, .note(noteID: sampleNoteID)),
]

struct SelectionDecodingTests {
    @Test(arguments: frozenContract)
    func everyKindOfTheFrozenContractDecodes(json: String, expected: Selection) throws {
        #expect(
            try decode(Selection.self, json) == expected,
            "\(json) decoded to something other than \(expected) — a stored Practice would resolve to the wrong content"
        )
    }

    @Test func unknownKindThrows() {
        #expect(throws: (any Error).self) {
            try decode(Selection.self, #"{"kind":"made_up","x":1}"#)
        }
    }
}

struct GoalDecodingTests {
    @Test func aCountWithNoNumberToReachSurvivesTheRoundTrip() throws {
        let json = try Goal.counted.storedJSON
        #expect(try Goal(storedJSON: json) == .counted)
        #expect(Goal.counted.count == nil)
    }
}

struct ProgramDecodingTests {
    private let programJSON = #"""
    {
      "id": 101,
      "position": 1,
      "name": "Waking",
      "name_ar": "AR",
      "schedule": {
        "resets": "daily",
        "daily": { "from": {"anchor":"fajr","offset_minutes":0}, "to": {"anchor":"sunrise","offset_minutes":0} }
      },
      "practices": [
        { "id": 10101, "selection": {"kind":"dhikr","dhikr_id":15}, "goal": {"count":1,"open":false}, "proof": [19] },
        {
          "id": 10104, "selection": {"kind":"quran_ayah_range","from_ayah_id":3190,"to_ayah_id":3200},
          "goal": {"count":1,"open":false}
        }
      ]
    }
    """#

    @Test func decodesProgramTree() throws {
        let program = try decode(Program.self, programJSON)
        #expect(program.id == .shipped(101))
        #expect(program.position == 1)
        #expect(program.arabicName == "AR")
        #expect(program.schedule?.daily?.from.anchor == .fajr)
        #expect(program.practices.count == 2)
        #expect(program.practices[0].id == .shipped(10101))
        #expect(program.practices[0].selection == .dhikr(dhikrID: 15))
        #expect(program.practices[0].goal == Goal(count: 1, open: false))
        #expect(program.practices[0].proof == [19])
    }

    @Test func absentProofDefaultsToEmpty() throws {
        let program = try decode(Program.self, programJSON)
        #expect(program.practices[1].proof.isEmpty)
    }

    @Test func aProgramWithNoScheduleDecodesAsUntimed() throws {
        let program = try decode(
            Program.self,
            #"{"id": 1001, "position": 10, "name": "Leaving the home", "practices": []}"#
        )

        #expect(program.schedule == nil, "an absent schedule came back as \(String(describing: program.schedule))")
        #expect(program.isUntimed)
    }
}

struct AuthoredShapeTests {
    @Test func everySelectionKindSurvivesTheRoundTrip() throws {
        var checked = 0

        for (_, selection) in frozenContract {
            let json = try selection.storedJSON
            #expect(
                try Selection(storedJSON: json) == selection,
                "\(selection) came back as something else from its own shape \(json)"
            )
            checked += 1
        }
        #expect(checked > 0, "no Selection kind was round-tripped — the frozen contract table is empty")
    }

    @Test func anIDKeepsTheTextItIsStoredAs() throws {
        let own = try #require(UUID(uuidString: "00000000-0000-0000-0000-00000000000B"))
        for (id, text) in [
            (ContentID.shipped(2701), "pack.2701"), (.own(own), "custom.00000000-0000-0000-0000-00000000000B"),
        ] {
            #expect(id.identifierToken == text && text == "\(id)")
            #expect(ContentID(identifierToken: text) == id)
        }
        #expect(ContentID(identifierToken: "shipped.2701") == nil)
    }

    @Test func aWholeAyahKeepsTheShapeItWasStoredIn() throws {
        for selection in [Selection.quranAyah(ayahID: 2255), .quranAyahRange(fromAyahID: 3190, toAyahID: 3200)] {
            let json = try selection.storedJSON
            #expect(
                !json.contains("_word"),
                "\(json) gained a word key, so a stored whole-āyah Practice no longer matches its own shape"
            )
        }
    }

    @Test func aScheduleOfTheReadersDecodesInADocumentOfTheCorpus() throws {
        let schedule = Schedule(
            resets: .weekly,
            daily: DailyWindow(
                from: AnchoredTime(anchor: .maghrib, offsetMinutes: -10),
                until: AnchoredTime(anchor: .fajr, offsetMinutes: 5)
            ),
            weekly: WeeklyDays(days: [.fri]),
            monthly: MonthlyHijriDays(hijriDays: [13, 14, 15]),
            yearly: YearlyHijriMonths(hijriMonths: [.ramadan])
        )
        let json = try schedule.storedJSON
        let program = try decode(
            Program.self,
            #"{"id": 1, "position": 1, "name": "x", "schedule": \#(json), "practices": []}"#
        )

        #expect(try Schedule(storedJSON: json) == schedule)
        #expect(program.schedule == schedule)
    }

    @Test func aScheduleNamingNoDayAndNoHoursOpensNoWindow() {
        #expect(!Schedule(resets: .daily, daily: nil).opensWindow)
        #expect(Schedule(resets: .weekly, daily: nil, weekly: WeeklyDays(days: [.fri])).opensWindow)
    }

    @Test func textThatIsNotTheAuthoredShapeIsRefused() {
        #expect(throws: DecodingError.self) { try Schedule(storedJSON: "{}") }
        #expect(throws: DecodingError.self) { try Selection(storedJSON: #"{"kind":"made_up"}"#) }
    }
}
