import SwiftUI
import WirdDomain

/// A Program on its own view: its picture, its name over a second line, and the ring.
struct WideCard: View {
    let program: Program
    let detail: Text
    let share: Double
    let done: Text

    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.colorSchemeContrast) private var contrast

    private var showsPicture: Bool { textSize < .accessibility4 }

    var body: some View {
        let picture = pictures.picture(of: program)
        HStack(spacing: 12) {
            if showsPicture {
                let shape = ConcentricRectangle(corners: .concentric(minimum: .fixed(Corner.picture)), isUniform: true)
                picture.cover
                    .resizable()
                    .frame(width: Size.cardPicture, height: Size.cardPicture)
                    .overlay { shape.stroke(.pictureHairline, lineWidth: 2) }
                    .clipShape(shape)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                ProgramName(program: program).font(.headline)
                detail
                    .font(.footnote)
                    .foregroundStyle(contrast == .increased ? .white : .cardTextSmall)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Ring(share, done: done, width: 20)
        }
        .padding(.vertical, 8)
        .padding(.leading, showsPicture ? 8 : 16)
        .padding(.trailing, 16)
        .frame(minHeight: Size.card)
        .onPicture(picture.ground, corner: Corner.card)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Stands on a Program's picture, blurred and darkened, as a wide card and a chip do.
    func onPicture(_ picture: Image, corner: CGFloat) -> some View {
        background {
            Color.clear
                .overlay { picture.resizable().scaledToFill().padding(-48) }
                .overlay(.cardWash)
                .accessibilityHidden(true)
        }
        .onCard(corner: corner)
    }

    func onCard(corner: CGFloat) -> some View {
        clipShape(.rect(cornerRadius: corner))
            .containerShape(.rect(cornerRadius: corner))
            .contentShape(.rect(cornerRadius: corner))
            .contentShape(.contextMenuPreview, .rect(cornerRadius: corner))
            .environment(\.colorScheme, .dark)
            .accessibilityIgnoresInvertColors()
    }
}

#if DEBUG
    #Preview("Half read", traits: .english) {
        WideCard(program: .timedSample, detail: Text("Every day"), share: 0.5, done: Text("Read")).padding()
    }
#endif
