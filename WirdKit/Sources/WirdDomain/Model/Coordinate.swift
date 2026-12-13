/// Where prayer times are computed for.
public struct Coordinate: Sendable, Equatable, Codable {
    /// Degrees north, negative in the south.
    public let latitude: Double
    /// Degrees east, negative in the west.
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}
