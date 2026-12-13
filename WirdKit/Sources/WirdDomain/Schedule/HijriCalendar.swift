import Foundation

/// The one Hijri calendar in the app.
public enum HijriCalendar {
    /// The Umm al-Qura calendar in a time zone.
    public static func calendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = timeZone
        return calendar
    }

    /// The instant re-reckoned onto the religious day it belongs to, which begins at Maghrib.
    public static func reckoning(_ instant: Date, maghrib: Date, in timeZone: TimeZone) -> Date {
        guard instant >= maghrib else { return instant }
        return calendar(in: timeZone).date(byAdding: .day, value: 1, to: instant) ?? instant
    }
}
