import SwiftUI

/// The Qurʾān reading the first open makes, before it is made.
struct QuranReadingRow: View {
    let detail: Text

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: 12) {
            if !textSize.isAccessibilitySize {
                ProgramPicture(named: ProgramPicture.forTheReadersOwn).cover
                    .resizable()
                    .frame(width: Size.rowPicture, height: Size.rowPicture)
                    .clipShape(.rect(cornerRadius: Corner.picture))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Qur’an reading").font(.body)
                detail
                    .font(.subheadline)
                    .foregroundStyle(Color(.secondaryLabel))
            }
        }
        .accessibilityElement(children: .combine)
    }
}
