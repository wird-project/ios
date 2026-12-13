import SwiftUI
import UIKit

extension View {
    /// The iPhone's screen stays on while this is seen.
    func keepsAwake() -> some View {
        modifier(KeepsAwake())
    }
}

/// One reader often opens over another, so the screen may sleep again only once the last has closed.
private struct KeepsAwake: ViewModifier {
    private static var seen = 0 {
        didSet { UIApplication.shared.isIdleTimerDisabled = seen > 0 }
    }

    @State private var isSeen = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                if !isSeen {
                    isSeen = true
                    Self.seen += 1
                }
            }
            .onDisappear {
                if isSeen {
                    isSeen = false
                    Self.seen -= 1
                }
            }
    }
}
