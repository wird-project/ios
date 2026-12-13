/// The two depressions below the horizon that a calculation method is, in the end, made of.
public struct TwilightAngles: Sendable, Equatable, Codable {
    /// Degrees below the horizon at Fajr.
    public var fajr: Double
    /// Degrees below the horizon at Isha.
    public var isha: Double

    /// The angles a reader can choose.
    public static let range: ClosedRange<Double> = 8 ... 25

    /// The angles `.custom` opens on before a reader sets their own.
    public static let muslimWorldLeague = TwilightAngles(fajr: 18, isha: 17)

    public init(fajr: Double, isha: Double) {
        self.fajr = fajr.clamped(to: Self.range)
        self.isha = isha.clamped(to: Self.range)
    }
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
