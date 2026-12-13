import SwiftUI
import WirdDomain
import WirdUI

/// One of the reader's own twilight angles, typed. It counts, and today's times follow, once the field is left.
struct AngleRow: View {
    let title: LocalizedStringKey
    @Binding var angle: Double

    @Environment(\.locale) private var locale
    @State private var typed = ""
    /// Whether what was typed last is no angle to choose.
    @State private var isOutside = false
    @FocusState private var isTyping: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).accessibilityHidden(true)
                Spacer()
                field
            }
            if isOutside {
                Text(range)
                    .font(.footnote)
                    .foregroundStyle(Color(.secondaryLabel))
            }
        }
        .onAppear { typed = shown }
        .onChange(of: isTyping) {
            if isTyping {
                isOutside = false
            } else {
                settle()
            }
        }
        .onDisappear(perform: settle)
    }

    private var field: some View {
        HStack(spacing: 0) {
            TextField("", text: $typed)
                .keyboardType(.decimalPad)
                .focused($isTyping)
                .multilineTextAlignment(.trailing)
                .fixedSize()
            Text(verbatim: "°").accessibilityHidden(true)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityLabel(Text(title))
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(.fill.tertiary, in: .rect(cornerRadius: Corner.picture))
        .toolbar {
            if isTyping {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(role: .confirm) { isTyping = false }
                }
            }
        }
    }

    private var range: String {
        let (least, most) = (TwilightAngles.range.lowerBound, TwilightAngles.range.upperBound)
        return String(
            localized: "From \(Int(least).written(in: locale)) to \(Int(most).written(in: locale)) degrees",
            locale: locale
        )
    }

    private var shown: String {
        angle.formatted(.number.precision(.fractionLength(0 ... 1)).grouping(.never).locale(locale))
    }

    private func settle() {
        guard typed != shown else { return }
        let settled = Self.settled(typed, last: angle)
        angle = settled.angle
        isOutside = settled.isOutside
        typed = shown
        if isOutside {
            announce(range)
        }
    }

    /// What an angle is once its field is left: what was typed, or the last one where that is none to choose.
    static func settled(_ typed: String, last: Double) -> (angle: Double, isOutside: Bool) {
        guard let typed = degrees(typed) else { return (last, false) }
        return TwilightAngles.range.contains(typed) ? (typed, false) : (last, true)
    }

    /// Reads degrees from whichever digits the keyboard gave, with a point or comma before any fraction.
    static func degrees(_ typed: String) -> Double? {
        let plain = typed.map { character -> String in
            if let digit = character.wholeNumberValue, (0 ... 9).contains(digit) {
                return String(digit)
            }
            return [".", ",", "٫"].contains(character) ? "." : ""
        }.joined()
        return Double(plain)
    }
}
