import Foundation

extension Date {
    /// On 6 Rabīʿ I 1448.
    static let noonInMakkah = Date(timeIntervalSince1970: 1_787_130_000)
}

/// A clock for the app, the same whenever the tests run. It goes on a second each time it is read: an opening is
/// known by its moment, so no two may share one.
func clock(from start: Date = .noonInMakkah) -> () -> Date {
    var now = start
    return {
        now += 1
        return now
    }
}

/// Waits for what the app does in its own time: 500 looks, ten seconds or more. Whether it came. Looks are counted and
/// not seconds, which pass while other tests hold the main actor and the app does nothing.
@MainActor
@discardableResult
func comes(_ isSo: @MainActor () throws -> Bool) async throws -> Bool {
    for _ in 0 ..< 500 {
        if try isSo() {
            return true
        }
        try await Task.sleep(for: .milliseconds(20))
    }
    return try isSo()
}
