import SwiftUI

/// How strongly the reading vibrates.
enum Vibration: String, CaseIterable {
    case off, light, medium, strong

    var name: LocalizedStringKey {
        switch self {
        case .off: "reading-themes-settings.vibration-off"
        case .light: "reading-themes-settings.vibration-light"
        case .medium: "reading-themes-settings.vibration-medium"
        case .strong: "reading-themes-settings.vibration-strong"
        }
    }

    /// A haptic of `intensity` as strong as this.
    func impact(_ flexibility: SensoryFeedback.Flexibility, _ intensity: Double) -> SensoryFeedback? {
        let scale: Double? = switch self {
        case .off: nil
        case .light: 0.6
        case .medium: 1
        case .strong: 1.6
        }
        return scale.map { .impact(flexibility: flexibility, intensity: min(1, intensity * $0)) }
    }
}
