import Foundation

/// The corpus's own spelling.
public enum Weekday: String, Sendable, Equatable, Codable, CaseIterable {
    case mon, tue, wed, thu, fri, sat, sun

    /// `Calendar`'s Gregorian numbering, where Sunday is 1.
    public var calendarValue: Int {
        switch self {
        case .sun: 1
        case .mon: 2
        case .tue: 3
        case .wed: 4
        case .thu: 5
        case .fri: 6
        case .sat: 7
        }
    }
}

/// The days of the week a Program is for.
public struct WeeklyDays: Sendable, Equatable, Codable {
    /// The days, each from the Maghrib before it.
    public let days: [Weekday]

    public init(days: [Weekday]) {
        self.days = days
    }
}
