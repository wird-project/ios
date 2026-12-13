import Foundation
import Testing
@testable import WirdDomain

/// August 2026 in Makkah, and Programs to be said in it.
protocol SittingBench {}

extension SittingBench {
    var evaluator: ScheduleEvaluator { ScheduleEvaluator() }
    var riyadh: TimeZone { TimeZone(identifier: "Asia/Riyadh")! }

    var context: EvaluationContext { context(Coordinate(latitude: 21.4225, longitude: 39.8262)) }

    func context(_ place: Coordinate) -> EvaluationContext {
        EvaluationContext(coordinate: place, parameters: .neutral, timeZone: riyadh)
    }

    /// Twelve āyāt, three to a page.
    static var ayat: [SharedRange.Ayah] { (1 ... 12).map { SharedRange.Ayah(id: $0, unit: ($0 + 2) / 3) } }

    static var practices: [Practice] {
        (1 ... 2).map { Practice(id: .shipped($0), selection: .dhikr(dhikrID: $0), goal: nil, proof: []) }
    }

    static func reading(resets: Schedule.Reset) -> Program {
        program(resets: resets, practices: [
            Practice(
                id: .shipped(1), selection: .quranSurah(surahID: 2), goal: nil,
                share: Share(amount: 2, unit: .pages), proof: []
            ),
        ])
    }

    static func program(
        resets: Schedule.Reset,
        until end: PrayerAnchor = .dhuhr,
        weekStart: Weekday? = nil,
        practices: [Practice] = practices,
        isReading: Bool = false
    ) -> Program {
        Program(
            id: .shipped(2701), position: 1, name: nil, arabicName: nil,
            schedule: Schedule(
                resets: resets,
                daily: DailyWindow(
                    from: AnchoredTime(anchor: .fajr, offsetMinutes: 0),
                    until: AnchoredTime(anchor: end, offsetMinutes: 0)
                ),
                weekStart: weekStart
            ),
            practices: practices,
            isReading: isReading
        )
    }

    func at(_ day: Int, hour: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = riyadh
        return try #require(calendar.date(from: DateComponents(year: 2026, month: 8, day: day, hour: hour)))
    }

    func maghrib(on date: Date) -> Date? {
        AdhanPrayerTimes().prayerDay(on: date, at: context.coordinate, using: .neutral, in: riyadh)?.maghrib
    }
}
