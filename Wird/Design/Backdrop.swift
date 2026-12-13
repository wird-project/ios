import SwiftUI
import WirdDomain

/// What a reading stands on: its picture, a colour, or the plain page.
struct Backdrop: View {
    let picture: ProgramPicture?
    let colour: GroundColour?

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    /// A picture is dark, and so is Slate, whatever the phone is in.
    var isDark: Bool { picture != nil || colour?.isDark == true }

    var body: some View {
        if let picture {
            Group {
                if reduceTransparency {
                    picture.solid
                } else {
                    Color.clear.overlay { picture.reading.resizable().scaledToFill() }
                }
            }
            .overlay(.pictureWash)
            .clipped()
            .ignoresSafeArea()
            .accessibilityIgnoresInvertColors()
            .accessibilityHidden(true)
        } else {
            (colour?.page ?? Color(.systemBackground)).ignoresSafeArea()
        }
    }
}

#if DEBUG
    #Preview("A picture", traits: .english) {
        Backdrop(picture: SampleApp.english.pictures.picture(of: .timedSample), colour: nil)
    }
#endif
