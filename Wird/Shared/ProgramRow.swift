import SwiftUI
import WirdDomain
import WirdUI

/// A Program in a list. What stands at its end is the list's own.
struct ProgramRow: View {
    let program: Program
    var detail: Text?

    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: 12) {
            if !textSize.isAccessibilitySize {
                pictures.picture(of: program).cover
                    .resizable()
                    .frame(width: Size.rowPicture, height: Size.rowPicture)
                    .clipShape(.rect(cornerRadius: Corner.picture))
                    .accessibilityIgnoresInvertColors()
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                ProgramName(program: program).font(.body)
                detail?
                    .font(.subheadline)
                    .foregroundStyle(Color(.secondaryLabel))
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct ProgramName: View {
    let program: Program

    @Environment(\.locale) private var locale

    var body: some View {
        if let name = program.display(arabicUI: locale.language.languageCode == .arabic) {
            Text.name(name)
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        List { ProgramRow(program: .timedSample, detail: Text("Every day")) }
    }

    #Preview("Arabic", traits: .arabic) {
        List { ProgramRow(program: .timedSample) }
    }
#endif
