import SwiftUI
import WirdDomain

extension ReadingCue {
    /// How it is felt, at the reader's own strength.
    func feedback(_ vibration: Vibration) -> SensoryFeedback? {
        switch kind {
        case .count: vibration.impact(.soft, 0.4)
        case .practiceComplete: vibration.impact(.solid, 0.6)
        case .sittingComplete: vibration.impact(.soft, 1)
        case .swipe: vibration.impact(.solid, 0.3)
        }
    }
}
