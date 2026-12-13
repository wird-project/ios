/// A prayer-time calculation method.
public enum CalculationMethodID: String, Sendable, CaseIterable, Codable {
    case muslimWorldLeague, egyptian, karachi, ummAlQura, dubai
    case moonsightingCommittee, northAmerica, kuwait, qatar, singapore, tehran, turkey
    case custom
}
