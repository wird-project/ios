import SwiftUI
import UIKit

/// The phone's own brightness.
struct BrightnessSlider: View {
    @State private var brightness = Self.screen?.brightness ?? 0.5

    private static var screen: UIScreen? {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.screen }.first
    }

    var body: some View {
        Slider(value: $brightness) {
            Text("Brightness")
        } minimumValueLabel: {
            Image(systemName: "sun.min").accessibilityHidden(true)
        } maximumValueLabel: {
            Image(systemName: "sun.max").accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .onChange(of: brightness) { Self.screen?.brightness = brightness }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        BrightnessSlider().padding()
    }
#endif
