import SwiftUI
import WirdDomain
import WirdUI

/// A Program's picture over its name, and the Collection it is in.
struct ProgramHead: View {
    let program: Program
    let collection: (text: String, isArabic: Bool)?
    @Binding var isNameShown: Bool

    @Environment(ProgramPictures.self) private var pictures

    var body: some View {
        VStack(spacing: 2) {
            pictures.picture(of: program).window
                .resizable()
                .scaledToFill()
                .frame(width: 96, height: 128)
                .clipShape(.rect(cornerRadius: Corner.card))
                .accessibilityIgnoresInvertColors()
                .accessibilityHidden(true)
                .padding(.bottom, 10)
            ProgramName(program: program)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .onScrollVisibilityChange(threshold: 0.01) { isNameShown = $0 }
            if let collection {
                Text.name(collection)
                    .font(.body)
                    .foregroundStyle(.readingTextSmall)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(EdgeInsets(top: 12, leading: 16, bottom: 0, trailing: 16))
    }
}

/// The Program's picture behind its page, blurred, or its one colour where transparency is reduced.
struct ProgramGround: View {
    let program: Program

    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let picture = pictures.picture(of: program)
        Group {
            if reduceTransparency {
                picture.solid
            } else {
                Color.clear.overlay { picture.reading.resizable().scaledToFill() }.overlay(.pictureWash)
            }
        }
        .clipped()
        .ignoresSafeArea()
        .accessibilityIgnoresInvertColors()
        .accessibilityHidden(true)
    }
}
