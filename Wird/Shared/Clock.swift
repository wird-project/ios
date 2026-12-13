import Foundation

nonisolated extension Date {
    /// «11:52 AM»
    func clock(in locale: Locale) -> String {
        formatted(.dateTime.hour().minute().locale(locale))
    }
}
