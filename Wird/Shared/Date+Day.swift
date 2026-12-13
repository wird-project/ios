import Foundation

extension Date {
    /// «Today» and «Yesterday», made once and not for each row.
    private static let named: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()

    /// The day an āyah was kept: «Today», «Yesterday», the day's name within the week, then the date.
    func day(in locale: Locale) -> String {
        let calendar = Calendar.autoupdatingCurrent
        let age = calendar.dateComponents([.day], from: calendar.startOfDay(for: self), to: .now).day ?? 0
        if age < 2 {
            let formatter = Self.named
            if formatter.locale != locale {
                formatter.locale = locale
            }
            return formatter.string(from: self)
        }
        if age < 7 {
            return formatted(.dateTime.weekday(.wide).locale(locale))
        }
        let day = Date.FormatStyle.dateTime.day().month(.wide).locale(locale)
        return formatted(calendar.isDate(self, equalTo: .now, toGranularity: .year) ? day : day.year())
    }
}
