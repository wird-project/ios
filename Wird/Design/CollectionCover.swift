import SwiftUI
import WirdDomain
import WirdUI

/// A Collection's book: a drawn hardcover in its colour, with no words on it. The spine stands where the name's
/// language begins. Never spoken.
struct CollectionCover: View {
    let name: String?
    let colour: CollectionColour
    var width: CGFloat = 115

    @Environment(\.layoutDirection) private var direction

    private var scale: CGFloat { width / 115 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(colour.ground)
            shine
            hinge
        }
        .frame(width: width, height: width * 172 / 115)
        .clipShape(shape)
        .shadow(color: .black.opacity(0.22), radius: 6 * scale, y: 5 * scale)
        .shadow(color: .black.opacity(0.15), radius: 1 * scale, y: 1 * scale)
        .environment(\.layoutDirection, name?.direction ?? direction)
        .accessibilityIgnoresInvertColors()
        .accessibilityHidden(true)
    }

    private var shine: LinearGradient {
        let stops: [Gradient.Stop] = [
            .init(color: .black.opacity(0.2), location: 0),
            .init(color: .black.opacity(0), location: 0.12),
            .init(color: .white.opacity(0), location: 0.55),
            .init(color: .white.opacity(0.12), location: 1),
        ]
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }

    private var hinge: some View {
        HStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black.opacity(0.32), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: 5 * scale)
            Color.white.opacity(0.12)
                .frame(width: scale)
        }
        .padding(.leading, 6 * scale)
    }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 2 * scale, bottomLeadingRadius: 2 * scale,
            bottomTrailingRadius: 6 * scale, topTrailingRadius: 6 * scale
        )
    }
}

extension CollectionColour {
    /// What it is called, as the Edit Collection sheet and VoiceOver say it.
    var name: LocalizedStringKey {
        LocalizedStringKey("cover." + rawValue)
    }

    var ground: AnyShapeStyle {
        switch self {
        case .leather: AnyShapeStyle(LinearGradient(
                colors: [Color(hex: 0x6A4714), Color(hex: 0x47362A)],
                startPoint: .top,
                endPoint: .bottom
            ))
        case .parchment: AnyShapeStyle(LinearGradient(
                colors: [Color(hex: 0xF6EFE2), Color(hex: 0xEADFCB)],
                startPoint: .top,
                endPoint: .bottom
            ))
        default: AnyShapeStyle(swatch)
        }
    }

    /// The colour as one flat value, for a swatch.
    var swatch: Color {
        switch self {
        case .rosewood: Color(hex: 0x80514C)
        case .henna: Color(hex: 0x96401A)
        case .saffron: Color(hex: 0x855400)
        case .leather: Color(hex: 0x47362A)
        case .olive: Color(hex: 0x415A1E)
        case .emerald: Color(hex: 0x00615F)
        case .ink: Color(hex: 0x34495E)
        case .indigo: Color(hex: 0x1C3A6B)
        case .violet: Color(hex: 0x5A2A73)
        case .pomegranate: Color(hex: 0x7A1F35)
        case .parchment: Color(hex: 0xF6EFE2)
        }
    }
}

#if DEBUG
    #Preview("Each colour", traits: .english) {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 20) {
                ForEach(CollectionColour.allCases, id: \.self) { CollectionCover(name: nil, colour: $0) }
            }
            .padding()
        }
    }
#endif
