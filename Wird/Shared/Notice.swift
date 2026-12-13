import SwiftUI

/// Says for a moment that something was done.
struct Notice: Equatable {
    let id = UUID()
    let text: String
    let symbol: String
    let seconds: Double

    static var copied: Notice {
        Notice(text: String(localized: "Copied"), symbol: "document.on.document.fill", seconds: 1.5)
    }

    /// A text was added to a Program of the reader's own.
    static func added(to program: String) -> Notice {
        Notice(text: String(localized: "Added to “\(program)”"), symbol: "checkmark", seconds: 3)
    }
}

extension View {
    /// Shown above `foot` for its seconds, and said.
    func notice(_ notice: Binding<Notice?>, above foot: CGFloat) -> some View {
        overlay(alignment: .bottom) {
            ZStack {
                if let shown = notice.wrappedValue {
                    Label(shown.text, systemImage: shown.symbol)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .glassEffect()
                        .padding(.horizontal, 16)
                        .padding(.bottom, foot)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
            .animation(.progress, value: notice.wrappedValue)
        }
        .onChange(of: notice.wrappedValue?.id) {
            notice.wrappedValue.map { announce($0.text) }
        }
        .task(id: notice.wrappedValue) {
            try? await Task.sleep(for: .seconds(notice.wrappedValue?.seconds ?? 0))
            if !Task.isCancelled {
                notice.wrappedValue = nil
            }
        }
    }
}
