import XCTest

extension XCTestCase {
    /// Where the sun says nine in the morning now, so that what the morning opens is open whenever the test runs.
    var placeWhereItIsNine: String {
        let hour = Date.now.timeIntervalSince1970.truncatingRemainder(dividingBy: 86400) / 3600
        let longitude = (9 - hour) * 15
        return "21.4225,\(longitude < -180 ? longitude + 360 : longitude)"
    }
}
