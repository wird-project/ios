import SwiftUI
import WirdDomain

/// One row that slides, its last tile cut by the sheet's edge.
struct GroundsRow: View {
    @Binding var ground: ReadingGround
    let choices: [ReadingGround]
    let programPicture: ProgramPicture?
    let chosen: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position = ScrollPosition(idType: ReadingGround.self)

    /// A picture chosen in a Program is «Picture» in the Qur'an.
    private var current: ReadingGround { choices.contains(ground) ? ground : .automatic }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(Array(choices.enumerated()), id: \.element) { index, choice in
                    Button { choose(choice) } label: {
                        GroundTile(ground: choice, isChosen: choice == current, programPicture: programPicture)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(choice.name)
                    .accessibilityValue("\((index + 1).written(in: locale)) of \(choices.count.written(in: locale))")
                    .accessibilityAddTraits(choice == current ? .isSelected : [])
                }
            }
            .scrollTargetLayout()
        }
        .scrollPosition($position)
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .accessibilityElement(children: .contain)
        .onAppear { position.scrollTo(id: current, anchor: .center) }
    }

    private func choose(_ choice: ReadingGround) {
        ground = choice
        chosen()
        withAnimation(reduceMotion ? nil : .smooth) { position.scrollTo(id: choice, anchor: .center) }
    }
}

private struct GroundTile: View {
    let ground: ReadingGround
    let isChosen: Bool
    let programPicture: ProgramPicture?

    /// A sheet's own background is grey in the dark, and the page is black.
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var textSize

    private var gap: CGFloat { isChosen ? 6 : 0 }
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Corner.tile - gap) }

    var body: some View {
        Text(ground.name)
            .font(.subheadline.weight(isChosen ? .semibold : .regular))
            .foregroundStyle(colour?.text ?? (shown == nil ? .primary : .white))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(8)
            .frame(width: textSize.isAccessibilitySize ? 284 : 96)
            .frame(minHeight: textSize.isAccessibilitySize ? 92 : 84)
            .background { picture.clipShape(shape).padding(gap).accessibilityHidden(true) }
            .overlay {
                if isChosen {
                    RoundedRectangle(cornerRadius: Corner.tile).strokeBorder(.primary, lineWidth: 3)
                }
            }
            .contentShape(.rect)
    }

    private var colour: GroundColour? { ground.colour(in: scheme, contrast) }

    /// «Picture» with no picture, the Qur'an read freely, reads on the plain page.
    private var shown: ProgramPicture? { colour == nil ? ground.picture(for: programPicture) : nil }

    @ViewBuilder private var picture: some View {
        if let colour {
            colour.page.overlay { shape.strokeBorder(colour.faint, lineWidth: 1) }
        } else if let shown {
            filled(shown)
        } else {
            (scheme == .dark ? Color.black : .white).overlay { shape.strokeBorder(.separator, lineWidth: 1) }
        }
    }

    private func filled(_ picture: ProgramPicture) -> some View {
        Color.clear
            .overlay { picture.reading.resizable().scaledToFill() }
            .overlay(.pictureWash)
            .overlay(.pictureWashMushaf)
            .clipped()
            .accessibilityIgnoresInvertColors()
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        @Previewable @State var ground = ReadingGround.plain
        GroundsRow(ground: $ground, choices: ReadingGround.ofTheReadingScreen, programPicture: nil) {}
    }
#endif
