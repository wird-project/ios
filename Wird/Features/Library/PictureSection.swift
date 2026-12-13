import SwiftUI
import WirdDomain

/// The picture a Program will wear, and the way to another.
struct PictureSection: View {
    @Binding var draft: ProgramDraft

    @Environment(ProgramPictures.self) private var pictures
    @State private var isChoosing = false

    var body: some View {
        Section {
            VStack(spacing: 2) {
                pictures.picture(of: draft).window
                    .resizable()
                    .scaledToFill()
                    .frame(width: 84, height: 112)
                    .clipShape(.rect(cornerRadius: Corner.tile))
                    .accessibilityIgnoresInvertColors()
                    .accessibilityHidden(true)
                Button("edit.change-picture") { isChoosing = true }
                    .buttonStyle(.borderless)
                    .padding(.vertical, 7)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
            .listRowBackground(Color.clear)
            .listRowInsets(.all, 0)
        }
        .listSectionMargins(.vertical, 0)
        .sheet(isPresented: $isChoosing) {
            PictureSheet(draft: draft) { (draft.picture, draft.photo) = ($0, $1) }
        }
    }
}
