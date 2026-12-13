/// The reader's juristic position.
public struct PrayerParameters: Sendable, Equatable {
    /// The calculation method the reader chose.
    public var method: CalculationMethodID
    /// The reader's choice for Asr.
    public var madhhab: AsrMadhhab

    /// The rule for high latitudes, or `nil` to follow the latitude.
    public var highLatitudeRule: HighLatitudeRule?

    /// The reader's own twilight angles, read while `method` is `.custom`.
    public var customAngles: TwilightAngles

    public init(
        method: CalculationMethodID,
        madhhab: AsrMadhhab,
        highLatitudeRule: HighLatitudeRule?,
        customAngles: TwilightAngles = .muslimWorldLeague
    ) {
        self.method = method
        self.madhhab = madhhab
        self.highLatitudeRule = highLatitudeRule
        self.customAngles = customAngles
    }

    /// The default position, the same for every reader.
    public static let neutral = PrayerParameters(
        method: .muslimWorldLeague,
        madhhab: .standard,
        highLatitudeRule: nil
    )
}
