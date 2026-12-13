import SwiftUI
import WirdDomain

/// A Program open now: its window, until when, and how much of it is said.
struct LargeCard: View {
    let program: Program
    let until: Text
    /// How many Practices it has, or what it reads of the Qurʾān.
    let holding: String
    let share: Double
    /// «Said», or «Read» of a reading of the Qurʾān.
    let done: String

    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    static let width: CGFloat = 246

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                (share >= 1 ? Text(verbatim: done) : until)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .anchorPreference(key: CapsuleBounds.self, value: .bounds) { $0 }
                    .accessibilitySortPriority(1)
                Spacer(minLength: 0)
                if share > 0 {
                    Ring(share, done: Text(verbatim: done), width: 22)
                        .accessibilityHidden(share >= 1)
                }
            }
            .padding([.horizontal, .top], 14)
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 2) {
                ProgramName(program: program)
                    .font(.headline)
                    .accessibilitySortPriority(2)
                Text(verbatim: holding)
                    .font(.footnote)
                    .foregroundStyle(contrast == .increased ? .white : .cardTextSmall)
            }
            .multilineTextAlignment(.leading)
            .padding([.horizontal, .bottom], 14)
            .padding(.top, 44)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                VStack(spacing: 0) {
                    LinearGradient(
                        stops: [.init(color: .clear, location: 0.38), .init(color: .cardFadeMiddle, location: 1)],
                        startPoint: .top, endPoint: .bottom
                    )
                    .frame(height: 53)
                    LinearGradient(colors: [.cardFadeMiddle, .cardFadeFoot], startPoint: .top, endPoint: .bottom)
                }
            }
        }
        .frame(width: textSize.isAccessibilitySize ? nil : Self.width)
        .frame(minHeight: 328)
        .backgroundPreferenceValue(CapsuleBounds.self) { bounds in
            GeometryReader { card in
                Color.clear.overlay { picture.window.resizable().scaledToFill() }.clipped()
                if let bounds {
                    let place = card[bounds]
                    capsule
                        .frame(width: card.size.width, height: place.height)
                        .mask(alignment: .leading) {
                            RoundedRectangle(cornerRadius: Corner.tile).frame(width: place.width).offset(x: place.minX)
                        }
                        .offset(y: place.minY)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
        }
        .onCard(corner: Corner.cardLarge)
        .accessibilityElement(children: .combine)
    }

    private var picture: ProgramPicture { pictures.picture(of: program) }

    @ViewBuilder private var capsule: some View {
        if reduceTransparency || contrast == .increased {
            Color(.secondarySystemBackground)
        } else {
            picture.capsule.resizable().overlay(.pictureWash)
        }
    }
}

/// Where the words at the card's top stand, for the blurred picture behind them.
private struct CapsuleBounds: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}
